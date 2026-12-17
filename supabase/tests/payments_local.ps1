# Live check of the Flutter tuition adapter against the LOCAL Supabase stack.
# Creates two temporary students with one random password (never printed or stored), gives
# them bills and transactions, runs test/integration/supabase_payments_local_test.dart, then
# deletes everything again. Bills and transactions are written as postgres inside the local
# database container: the service role may not set paid_at or a final status, which only
# apply_verified_payment does. Seed data is not touched.
#   powershell -File supabase/tests/payments_local.ps1
$ErrorActionPreference = 'Stop'
$root = if ($PSScriptRoot) { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) } else { (Get-Location).Path }
$container = 'supabase_db_kampusone-local'
$status = @{}
# The CLI may print telemetry warnings on stderr; they must not stop the script.
$ErrorActionPreference = 'Continue'
npx.cmd --no-install supabase status -o env 2>$null | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
$ErrorActionPreference = 'Stop'
$api = $status['API_URL']; $publishable = $status['PUBLISHABLE_KEY']; $service = $status['SERVICE_ROLE_KEY']
if (-not $api) { throw 'Local Supabase is not running. Run `supabase start` first.' }
if ($api -notmatch '^http://127\.0\.0\.1:') { throw "Refusing to run against non-local API: $api" }

# Flutter is often missing from PATH in PowerShell; fall back to the SDK named by Android.
$flutter = $env:KAMPUSONE_TEST_FLUTTER
if (-not $flutter) { $flutter = (Get-Command flutter -ErrorAction SilentlyContinue).Source }
if (-not $flutter) {
  $sdk = (Get-Content "$root\android\local.properties" | Where-Object { $_ -match '^flutter\.sdk=' }) -replace '^flutter\.sdk=', '' -replace '\\\\', '\'
  $flutter = Join-Path $sdk 'bin\flutter.bat'
}

$headers = @{ apikey = $service; Authorization = "Bearer $service" }
$minimal = $headers + @{ Prefer = 'return=minimal' }
$program = '00000000-0000-4000-8000-000000000011'  # Teknik Informatika from the seed
$sm5 = '00000000-0000-4000-8000-000000000013'; $sm6 = '00000000-0000-4000-8000-000000000014'
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$created = @{}
$code = 1
try {
  foreach ($who in 'A', 'B') {
    $email = "pay-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created[$who] = $user.id
    $row = @{ id = $user.id; full_name = "Uji UKT $who"; role = 'student'; active = $true } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    $row = @{ id = $user.id; program_id = $program; nim = "TMP-$tag-$who"; entry_year = 2025 } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/students" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    Set-Item "env:KAMPUSONE_PAY_${who}_EMAIL" $email
    Set-Item "env:KAMPUSONE_PAY_${who}_PROFILE" $user.id
  }
  # A: an open semester-5 bill with a failed and a lapsed pending transaction, and a paid
  # semester-6 bill. B: an open bill with a live pending transaction.
  $a = $created['A']; $b = $created['B']
  @"
begin;
with a5 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$a','$sm5',5500000,'2026-12-20') returning id),
     a6 as (insert into public.bills(student_id,semester_id,amount_rp,due_on,paid_at) values('$a','$sm6',6000000,'2027-02-20',now()-interval '3 days') returning id),
     b5 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$b','$sm5',5000000,'2026-12-20') returning id)
insert into public.payments(bill_id,amount_rp,method,status,checkout_key,created_at,expires_at,finished_at)
select id,6000000,'va','success'::public.payment_status,gen_random_uuid(),now()-interval '3 days 10 minutes',now()-interval '3 days',now()-interval '3 days 5 minutes' from a6
union all select id,5500000,'qris','failed',gen_random_uuid(),now()-interval '2 hours',now()-interval '105 minutes',now()-interval '110 minutes' from a5
union all select id,5500000,'va','pending',gen_random_uuid(),now()-interval '30 minutes',now()-interval '15 minutes',null from a5
union all select id,5000000,'qris','pending',gen_random_uuid(),now()-interval '1 minute',now()+interval '14 minutes',null from b5;
commit;
"@ | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Could not create the temporary bills.' }
  'Temporary students created: 2, bills: 3, transactions: 4'

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_PAY_PASSWORD = $password
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_payments_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_PAY_PASSWORD') + ('A', 'B' | ForEach-Object { "KAMPUSONE_PAY_${_}_EMAIL"; "KAMPUSONE_PAY_${_}_PROFILE" })) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  if ($created.Count) {
    $ids = "'{$($created.Values -join ',')}'::uuid[]"
    $bills = "(select id from public.bills where student_id = any($ids))"
    @"
begin;
delete from public.notifications where recipient_id = any($ids);
delete from public.audit_logs where actor_id = any($ids) or entity_id in (select id from public.payments where bill_id in $bills);
delete from campus_private.gateway_events where payment_id in (select id from public.payments where bill_id in $bills);
delete from public.payments where bill_id in $bills;
delete from public.bills where student_id = any($ids);
delete from public.students where id = any($ids);
delete from public.profiles where id = any($ids);
commit;
"@ | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
    foreach ($id in $created.Values) {
      Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
    }
    $left = docker exec $container psql -U postgres -d postgres -At -c "select (select count(*) from public.bills where student_id = any($ids)) + (select count(*) from public.profiles where id = any($ids)) + (select count(*) from auth.users where id = any($ids))"
    "Cleanup: $left rows left (expected 0)"
    if ($left -ne '0') { $code = 1 }
  }
}
exit $code
