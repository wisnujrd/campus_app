# Live check of tuition transactions through the payments Edge Function on the LOCAL stack.
# The function must already be served from this checkout, for example from the repo root:
#   supabase functions serve --env-file supabase/functions/.env.local
# where the git-ignored env file holds only PAYMENT_SANDBOX=true. To check the refusal without
# the sandbox, serve with a file holding PAYMENT_SANDBOX=false and pass -Sandbox off.
#
# Creates three temporary students (paytx-<tag>-a/b/c@kampusone.invalid; c is inactive) with one
# random password (never printed or stored), gives them bills, some with a pending transaction
# already past its deadline, runs test/integration/supabase_payments_txn_local_test.dart, then
# deletes everything again, including the outcomes, notifications and audit rows the function
# caused. Bills and the lapsed transactions are written as postgres inside the local database
# container. Seed data is not touched.
#   powershell -File supabase/tests/payments_txn_local.ps1 [-Sandbox on|off]
param([ValidateSet('on', 'off')][string]$Sandbox = 'on')
$ErrorActionPreference = 'Stop'
$root = if ($PSScriptRoot) { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) } else { (Get-Location).Path }
$container = 'supabase_db_kampusone-local'
$status = @{}
# The Supabase CLI on PATH (for example installed with scoop) wins; otherwise the npx copy.
$supabase = (Get-Command supabase -ErrorAction SilentlyContinue).Source
# The CLI may print telemetry warnings on stderr; they must not stop the script.
$ErrorActionPreference = 'Continue'
Push-Location $root
try {
  $lines = if ($supabase) { & $supabase status -o env 2>$null } else { npx.cmd --no-install supabase status -o env 2>$null }
  $lines | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
}
finally { Pop-Location }
$ErrorActionPreference = 'Stop'
$api = $status['API_URL']; $publishable = $status['PUBLISHABLE_KEY']; $service = $status['SERVICE_ROLE_KEY']
if (-not $api) { throw 'Local Supabase is not running. Run `supabase start` first.' }
if ($api -notmatch '^http://127\.0\.0\.1:') { throw "Refusing to run against non-local API: $api" }

# Without a session the served function answers 401; anything else means it is not served.
$probe = try { (Invoke-WebRequest -Method Post -Uri "$api/functions/v1/payments" -Body '{}' -ContentType 'application/json' -UseBasicParsing).StatusCode } catch { [int]$_.Exception.Response.StatusCode }
if ($probe -ne 401) { throw "The payments function is not served (HTTP $probe). Run: supabase functions serve --env-file supabase/functions/.env.local" }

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
  # C is a student whose profile is inactive: the function must refuse to serve C.
  foreach ($who in 'A', 'B', 'C') {
    $email = "paytx-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created[$who] = $user.id
    $row = @{ id = $user.id; full_name = "Uji transaksi UKT $who"; role = 'student'; active = ($who -ne 'C') } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    $row = @{ id = $user.id; program_id = $program; nim = "TMP-$tag-$who"; entry_year = 2025 } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/students" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    Set-Item "env:KAMPUSONE_PAYTX_${who}_EMAIL" $email
    Set-Item "env:KAMPUSONE_PAYTX_${who}_PROFILE" $user.id
  }
  # A: an open semester-5 bill, and an open semester-6 bill whose pending transaction lapsed.
  # B: open bills for both semesters, each with a pending transaction past its deadline.
  # C: an open semester-5 bill that C, being inactive, may not pay.
  # A data-modifying CTE runs even when the final insert does not read it (a5).
  $a = $created['A']; $b = $created['B']; $c = $created['C']
  @"
begin;
with a5 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$a','$sm5',5500000,'2026-12-20') returning id),
     a6 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$a','$sm6',6000000,'2027-02-20') returning id),
     b5 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$b','$sm5',5000000,'2026-12-20') returning id),
     b6 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$b','$sm6',6500000,'2027-02-20') returning id),
     c5 as (insert into public.bills(student_id,semester_id,amount_rp,due_on) values('$c','$sm5',5000000,'2026-12-20') returning id)
insert into public.payments(bill_id,amount_rp,method,checkout_key,gateway_reference,created_at,expires_at)
select id,6000000,'va',gen_random_uuid(),'SIM-VA-TEST-$tag-A6',now()-interval '30 minutes',now()-interval '15 minutes' from a6
union all select id,5000000,'qris',gen_random_uuid(),'SIM-QRIS-TEST-$tag-B5',now()-interval '20 minutes',now()-interval '5 minutes' from b5
union all select id,6500000,'va',gen_random_uuid(),'SIM-VA-TEST-$tag-B6',now()-interval '16 minutes',now()-interval '1 minute' from b6;
commit;
"@ | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Could not create the temporary bills.' }
  'Temporary students created: 3 (1 inactive), bills: 5, lapsed transactions: 3'
  # RLS hides everything from an inactive profile, so the test learns C's bill from here.
  $env:KAMPUSONE_PAYTX_C_BILL = docker exec $container psql -U postgres -d postgres -At -c "select id from public.bills where student_id = '$c'"

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_PAYTX_PASSWORD = $password
  $env:KAMPUSONE_PAYTX_SANDBOX = $Sandbox
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_payments_txn_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_PAYTX_PASSWORD', 'KAMPUSONE_PAYTX_SANDBOX', 'KAMPUSONE_PAYTX_C_BILL') + ('A', 'B', 'C' | ForEach-Object { "KAMPUSONE_PAYTX_${_}_EMAIL"; "KAMPUSONE_PAYTX_${_}_PROFILE" })) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  if ($created.Count) {
    $ids = "'{$($created.Values -join ',')}'::uuid[]"
    $bills = "(select id from public.bills where student_id = any($ids))"
    # The outcome's audit row names no actor, only the transaction: keep the ids to find it.
    $found = docker exec $container psql -U postgres -d postgres -At -c "select coalesce(string_agg(id::text, ','), '') from public.payments where bill_id in $bills"
    $payments = "'{$found}'::uuid[]"
    @"
begin;
delete from public.notifications where recipient_id = any($ids) or entity_id = any($payments);
delete from public.audit_logs where actor_id = any($ids) or entity_id = any($payments);
delete from campus_private.gateway_events where payment_id = any($payments);
delete from public.payments where id = any($payments) or bill_id in $bills;
delete from public.bills where student_id = any($ids);
delete from public.students where id = any($ids);
delete from public.profiles where id = any($ids);
commit;
"@ | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
    foreach ($id in $created.Values) {
      Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
    }
    $left = docker exec $container psql -U postgres -d postgres -At -c "select (select count(*) from public.bills where student_id = any($ids)) + (select count(*) from public.payments where id = any($payments)) + (select count(*) from campus_private.gateway_events where payment_id = any($payments)) + (select count(*) from public.notifications where recipient_id = any($ids) or entity_id = any($payments)) + (select count(*) from public.audit_logs where actor_id = any($ids) or entity_id = any($payments)) + (select count(*) from public.students where id = any($ids)) + (select count(*) from public.profiles where id = any($ids)) + (select count(*) from auth.users where id = any($ids) or email like 'paytx-$tag-%')"
    $count = ($found -split ',' | Where-Object { $_ }).Count
    "Transactions removed: $count. Cleanup: $left rows left (expected 0)"
    if ($left -ne '0') { $code = 1 }
  }
}
exit $code
