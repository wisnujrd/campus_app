# Live check of the Flutter letter adapter and save_letter against the LOCAL Supabase stack.
# Creates two temporary students and an admin with one random password (never printed or
# stored), runs test/integration/supabase_letters_local_test.dart, then deletes everything
# again. History, issued letters and audit rows are append-only for the service role, so the
# cleanup runs as postgres inside the local database container. Seed data is not touched,
# apart from removing the notices that seed admins received about the temporary letters.
#   powershell -File supabase/tests/letters_local.ps1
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
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$accounts = [ordered]@{ A = 'student'; B = 'student'; ADMIN = 'admin' }
$created = @()
$code = 1
try {
  try {
    $probe = Invoke-WebRequest -Method Options -Uri "$api/functions/v1/campus-files" -Headers @{ Origin = 'http://localhost:3000' } -UseBasicParsing
    if ($probe.StatusCode -ne 204) { throw 'unexpected status' }
  } catch {
    throw 'campus-files Edge Function is not served. Run `npx supabase functions serve` in another terminal.'
  }
  foreach ($who in $accounts.Keys) {
    $email = "letter-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created += $user.id
    $row = @{ id = $user.id; full_name = "Uji Surat $who"; role = $accounts[$who]; active = $true } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    if ($accounts[$who] -eq 'student') {
      $nim = "TMP-$tag-$who"
      $row = @{ id = $user.id; program_id = $program; nim = $nim; entry_year = 2025 } | ConvertTo-Json
      Invoke-RestMethod -Method Post -Uri "$api/rest/v1/students" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
      Set-Item "env:KAMPUSONE_LETTER_${who}_NIM" $nim
    }
    Set-Item "env:KAMPUSONE_LETTER_${who}_EMAIL" $email
    if ($who -eq 'A') { $env:KAMPUSONE_LETTER_A_PROFILE = $user.id }
  }
  "Temporary accounts created: $($created.Count)"

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_LETTER_PASSWORD = $password
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_letters_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_LETTER_PASSWORD', 'KAMPUSONE_LETTER_A_PROFILE') + ($accounts.Keys | ForEach-Object { "KAMPUSONE_LETTER_${_}_EMAIL"; "KAMPUSONE_LETTER_${_}_NIM" })) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  if ($created.Count) {
    $ids = "'{$($created -join ',')}'::uuid[]"
    $letters = "(select id from public.letter_requests where student_id = any($ids))"
    $paths = & docker exec $container psql -U postgres -d postgres -At -F '|' -c "select bucket, object_path from public.attachment_objects where owner_id = any($ids)"
    foreach ($line in @($paths)) {
      if ($line -notmatch '^([^|]+)\|(.+)$') { continue }
      $bucket = $Matches[1]
      $escaped = (($Matches[2] -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
      try { Invoke-RestMethod -Method Delete -Uri "$api/storage/v1/object/$bucket/$escaped" -Headers $headers | Out-Null } catch { }
    }
    $cleanup = @"
begin;
delete from public.notifications where recipient_id = any($ids) or entity_id in $letters;
delete from public.audit_logs where actor_id = any($ids) or entity_id in $letters;
delete from public.issued_letters where request_id in $letters;
delete from public.letter_status_history where request_id in $letters;
delete from public.letter_requests where student_id = any($ids);
delete from public.attachment_objects where owner_id = any($ids);
delete from public.students where id = any($ids);
delete from public.profiles where id = any($ids);
commit;
"@
    $cleanup | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
    foreach ($id in $created) {
      Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
    }
    $left = docker exec $container psql -U postgres -d postgres -At -c "select (select count(*) from public.letter_requests where student_id = any($ids)) + (select count(*) from public.attachment_objects where owner_id = any($ids)) + (select count(*) from public.notifications where recipient_id = any($ids)) + (select count(*) from public.audit_logs where actor_id = any($ids)) + (select count(*) from public.profiles where id = any($ids)) + (select count(*) from auth.users where id = any($ids))"
    "Cleanup: $left rows left (expected 0)"
    if ($left -ne '0') { $code = 1 }
  }
}
exit $code
