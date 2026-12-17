# Live check of the Flutter notification adapter against the LOCAL Supabase stack.
# Creates two temporary students with one random password (never printed or stored),
# inserts their notices with the local service role, runs
# test/integration/supabase_notifications_local_test.dart, then deletes everything again.
# Seed users and seed notices are not touched.
#   powershell -File supabase/tests/notifications_local.ps1
$ErrorActionPreference = 'Stop'
$root = if ($PSScriptRoot) { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) } else { (Get-Location).Path }
$status = @{}
npx.cmd --no-install supabase status -o env 2>$null | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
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
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$ids = [ordered]@{}
$created = @()
$code = 1
try {
  foreach ($who in @('A', 'B')) {
    $email = "notice-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created += $user.id
    $ids[$who] = $user.id
    $row = @{ id = $user.id; full_name = "Uji Notifikasi $who"; role = 'student'; active = $true } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    Set-Item "env:KAMPUSONE_NOTICE_${who}_EMAIL" $email
  }
  "Temporary accounts created: $($created.Count)"

  $otherNotice = [guid]::NewGuid().ToString()
  $notices = @(
    @{ recipient_id = $ids.A; category = 'letters'; event_key = 'letter'; entity_id = [guid]::NewGuid().ToString(); payload = @{ status = 'submitted' }; dedupe_key = "test-$tag-1"; created_at = '2026-12-16T05:00:00Z' },
    @{ recipient_id = $ids.A; category = 'academic'; event_key = 'futureEvent'; dedupe_key = "test-$tag-2"; created_at = '2026-12-16T04:00:00Z' },
    @{ recipient_id = $ids.A; category = 'academic'; event_key = 'gradesPublished'; entity_id = [guid]::NewGuid().ToString(); dedupe_key = "test-$tag-3"; created_at = '2026-12-16T03:00:00Z' },
    @{ recipient_id = $ids.A; category = 'payment'; event_key = 'payment'; payload = @{ status = 'success' }; dedupe_key = "test-$tag-4"; created_at = '2026-12-16T02:00:00Z'; read_at = '2026-12-16T02:30:00Z' },
    @{ id = $otherNotice; recipient_id = $ids.B; category = 'letters'; event_key = 'letter'; payload = @{ status = 'review' }; dedupe_key = "test-$tag-5"; created_at = '2026-12-16T05:30:00Z' }
  )
  # One insert per row: the rows have different columns, and a missing payload takes the default.
  foreach ($notice in $notices) {
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/notifications" -Headers $minimal -Body ($notice | ConvertTo-Json -Depth 4) -ContentType 'application/json' | Out-Null
  }
  "Temporary notices created: $($notices.Count)"

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_NOTICE_PASSWORD = $password
  $env:KAMPUSONE_NOTICE_B_ID = $otherNotice
  $env:KAMPUSONE_NOTICE_A_PROFILE = $ids.A
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_notifications_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_NOTICE_PASSWORD', 'KAMPUSONE_NOTICE_B_ID', 'KAMPUSONE_NOTICE_A_PROFILE', 'KAMPUSONE_NOTICE_A_EMAIL', 'KAMPUSONE_NOTICE_B_EMAIL')) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  if ($created.Count) {
    $in = "in.($($created -join ','))"
    Invoke-RestMethod -Method Delete -Uri "$api/rest/v1/notifications?recipient_id=$in" -Headers $headers | Out-Null
    Invoke-RestMethod -Method Delete -Uri "$api/rest/v1/profiles?id=$in" -Headers $headers | Out-Null
    foreach ($id in $created) {
      Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
    }
    # Windows PowerShell 5.1 may hand back a JSON array as one object; count real rows only.
    $notes = 0; foreach ($row in @(Invoke-RestMethod -Method Get -Uri "$api/rest/v1/notifications?select=id&recipient_id=$in" -Headers $headers)) { if ($row) { $notes++ } }
    $left = 0; foreach ($row in @(Invoke-RestMethod -Method Get -Uri "$api/rest/v1/profiles?select=id&id=$in" -Headers $headers)) { if ($row) { $left++ } }
    $users = @($created | Where-Object {
        try { Invoke-RestMethod -Method Get -Uri "$api/auth/v1/admin/users/$_" -Headers $headers | Out-Null; $true } catch { $false }
      })
    "Cleanup: $notes notices, $left profiles and $($users.Count) Auth users left (expected 0, 0 and 0)"
    if ($notes -or $left -or $users.Count) { $code = 1 }
  }
}
exit $code
