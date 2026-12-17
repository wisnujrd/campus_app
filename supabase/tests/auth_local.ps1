# Live check of the Flutter Auth adapter against the LOCAL Supabase stack.
# Creates four temporary accounts with one random password (never printed or stored),
# runs test/integration/supabase_auth_local_test.dart, then deletes the accounts again.
# Seed users are not touched.
#   powershell -File supabase/tests/auth_local.ps1
$ErrorActionPreference = 'Stop'
$root = if ($PSScriptRoot) { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) } else { (Get-Location).Path }
$status = @{}
npx.cmd --no-install supabase status -o env 2>$null | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
$api = $status['API_URL']; $publishable = $status['PUBLISHABLE_KEY']; $service = $status['SERVICE_ROLE_KEY']
if (-not $api) { throw 'Local Supabase is not running. Run `supabase start` first.' }
if ($api -notmatch '^http://(127\.0\.0\.1|localhost):54321/?$') { throw "Refusing to run against non-local API: $api" }

# Flutter is often missing from PATH in PowerShell; fall back to the SDK named by Android.
$flutter = $env:KAMPUSONE_TEST_FLUTTER
if (-not $flutter) { $flutter = (Get-Command flutter -ErrorAction SilentlyContinue).Source }
if (-not $flutter) {
  $sdk = (Get-Content "$root\android\local.properties" | Where-Object { $_ -match '^flutter\.sdk=' }) -replace '^flutter\.sdk=', '' -replace '\\\\', '\'
  $flutter = Join-Path $sdk 'bin\flutter.bat'
}

$headers = @{ apikey = $service; Authorization = "Bearer $service" }
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$accounts = [ordered]@{
  STUDENT   = @{ role = 'student'; active = $true; name = 'Uji Auth Mahasiswa' }
  ADMIN     = @{ role = 'admin'; active = $true; name = 'Uji Auth Admin' }
  INACTIVE  = @{ role = 'lecturer'; active = $false; name = 'Uji Auth Nonaktif' }
  NOACADEMIC = @{ role = 'student'; active = $true; name = 'Uji tanpa identitas akademik' }
  NOPROFILE = $null
}
$created = @()
$code = 1
try {
  foreach ($kind in $accounts.Keys) {
    $email = "auth-$tag-$($kind.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created += $user.id
    $p = $accounts[$kind]
    if ($p) {
      $row = @{ id = $user.id; full_name = $p.name; role = $p.role; active = $p.active } | ConvertTo-Json
      Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers ($headers + @{ Prefer = 'return=minimal' }) -Body $row -ContentType 'application/json' | Out-Null
    }
    if ($kind -eq 'STUDENT') {
      $student = @{ id = $user.id; program_id = '00000000-0000-4000-8000-000000000011'; nim = "AUTH-$tag"; entry_year = 2024 } | ConvertTo-Json
      Invoke-RestMethod -Method Post -Uri "$api/rest/v1/students" -Headers $headers -Body $student -ContentType 'application/json' | Out-Null
    }
    Set-Item "env:KAMPUSONE_AUTH_$kind" $email
  }
  "Temporary accounts created: $($created.Count)"
  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_AUTH_PASSWORD = $password
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_auth_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_AUTH_PASSWORD') + ($accounts.Keys | ForEach-Object { "KAMPUSONE_AUTH_$_" })) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  foreach ($id in $created) {
    Invoke-RestMethod -Method Delete -Uri "$api/rest/v1/students?id=eq.$id" -Headers $headers | Out-Null
    Invoke-RestMethod -Method Delete -Uri "$api/rest/v1/profiles?id=eq.$id" -Headers $headers | Out-Null
    Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
  }
  if ($created.Count) {
    # Windows PowerShell 5.1 may hand back a JSON array as one object; count real rows only.
    $left = 0
    foreach ($row in @(Invoke-RestMethod -Method Get -Uri "$api/rest/v1/profiles?select=id&id=in.($($created -join ','))" -Headers $headers)) { if ($row) { $left++ } }
    $users = @($created | Where-Object {
        try { Invoke-RestMethod -Method Get -Uri "$api/auth/v1/admin/users/$_" -Headers $headers | Out-Null; $true } catch { $false }
      })
    "Cleanup: $left profiles and $($users.Count) Auth users left (expected 0 and 0)"
    if ($left -or $users.Count) { $code = 1 }
  }
}
exit $code
