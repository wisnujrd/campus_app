# Sets one password, typed by you, for the six seed accounts of the LOCAL Supabase stack,
# so the app can sign in against it. The password is never printed, stored or logged.
# It lasts until the next `supabase db reset`, which recreates the seed users without one.
#   powershell -File supabase/scripts/set_local_password.ps1
# A script can pass -Password as a SecureString instead of typing it.
param([SecureString]$Password)
$ErrorActionPreference = 'Stop'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + [Environment]::GetEnvironmentVariable('Path', 'Machine')
$status = @{}
supabase status -o env 2>$null | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
$api = $status['API_URL']; $service = $status['SERVICE_ROLE_KEY']
if (-not $api) { throw 'Local Supabase is not running. Run `supabase start` first.' }
if ($api -notmatch '^http://127\.0\.0\.1:') { throw "Refusing to run against non-local API: $api" }

function ConvertTo-Plain([SecureString]$secure) {
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}
# PowerShell names are case-insensitive, so the plain text needs its own name.
if ($Password) {
  $plain = ConvertTo-Plain $Password
} else {
  $plain = ConvertTo-Plain (Read-Host 'Password uji lokal (min. 8 karakter)' -AsSecureString)
  if ((ConvertTo-Plain (Read-Host 'Ulangi password' -AsSecureString)) -cne $plain) { throw 'Password tidak sama.' }
}
if ($plain.Length -lt 8) { throw 'Password minimal 8 karakter.' }

$headers = @{ apikey = $service; Authorization = "Bearer $service" }
$profiles = @{}
(Invoke-RestMethod -Method Get -Uri "$api/rest/v1/profiles?select=id,full_name,role,active" -Headers $headers) |
  ForEach-Object { $profiles[$_.id] = $_ }
$body = @{ password = $plain; email_confirm = $true } | ConvertTo-Json
$plain = $null
foreach ($n in 1..6) {
  $id = '00000000-0000-4000-8000-' + $n.ToString().PadLeft(12, '0')
  $user = Invoke-RestMethod -Method Put -Uri "$api/auth/v1/admin/users/$id" -Headers $headers -Body $body -ContentType 'application/json'
  $p = $profiles[$id]
  '{0,-30} {1,-9} {2}' -f $user.email, $p.role, $p.full_name
}
$body = $null
'Selesai. Login di aplikasi dengan salah satu email di atas dan password yang tadi diketik.'
