# HTTP checks for Auth JWT, PostgREST and Storage on the disposable local Supabase stack.
# Requires a freshly seeded local DB. Seed users get a random password generated here,
# never printed or stored. Run `supabase db reset --local` afterwards to drop them.
#   powershell -File supabase/tests/native_http.ps1
$ErrorActionPreference = 'Stop'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + [Environment]::GetEnvironmentVariable('Path', 'Machine')
$status = @{}
supabase status -o env 2>$null | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
$api = $status['API_URL']; $anon = $status['ANON_KEY']; $service = $status['SERVICE_ROLE_KEY']
if ($api -notmatch '^http://127\.0\.0\.1:') { throw "Refusing to run against non-local API: $api" }

$uuid = { param($n) '00000000-0000-4000-8000-' + $n.ToString().PadLeft(12, '0') }
$failures = 0
function Invoke-Api($method, $path, $token, $body = $null, $headers = @{}, $contentType = 'application/json', $key = $anon) {
  $h = @{ apikey = $key }
  if ($token) { $h['Authorization'] = "Bearer $token" }
  foreach ($k in $headers.Keys) { $h[$k] = $headers[$k] }
  $params = @{ Method = $method; Uri = "$api$path"; Headers = $h; UseBasicParsing = $true }
  if ($null -ne $body) { $params['Body'] = $body; $params['ContentType'] = $contentType }
  try {
    $r = Invoke-WebRequest @params
    return @{ Code = [int]$r.StatusCode; Body = $r.Content }
  } catch [System.Net.WebException] {
    $resp = $_.Exception.Response
    if (-not $resp) { throw }
    $text = if ($_.ErrorDetails) { $_.ErrorDetails.Message } else { '' }
    return @{ Code = [int]$resp.StatusCode; Body = $text }
  }
}
function Check($label, $condition, $detail = '') {
  if ($condition) { "PASS $label" } else { "FAIL $label $detail"; $script:failures++ }
}
# Windows PowerShell 5.1 returns a JSON array as one pipeline object, so enumerate it explicitly.
function Rows($r) { if ($r.Code -ne 200) { return -1 }; return ((ConvertFrom-Json $r.Body) | ForEach-Object { $_ } | Measure-Object).Count }
function CheckRows($label, $path, $token, $expected) {
  $r = Invoke-Api GET $path $token
  $n = Rows $r
  Check "$label = $expected" ($n -eq $expected) "(got $n, HTTP $($r.Code) $($r.Body))"
}

# Temporary passwords for seed identities through the Admin Auth API.
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tokens = @{}
foreach ($n in 1, 2, 4, 6) {
  $u = Invoke-Api PUT "/auth/v1/admin/users/$(& $uuid $n)" $service (@{ password = $password; email_confirm = $true } | ConvertTo-Json) -key $service
  Check "admin auth sets password for seed user $n" ($u.Code -eq 200) "($($u.Code) $($u.Body))"
  $login = Invoke-Api POST '/auth/v1/token?grant_type=password' $null (@{ email = "stage3-$n@kampusone.invalid"; password = $password } | ConvertTo-Json)
  Check "password login seed user $n" ($login.Code -eq 200) "($($login.Code) $($login.Body))"
  if ($login.Code -eq 200) { $tokens[$n] = (ConvertFrom-Json $login.Body).access_token }
}

# PostgREST with real JWTs.
$r = Invoke-Api GET '/rest/v1/profiles?select=id' $null
Check 'anon profiles denied' ($r.Code -in 401, 403) "($($r.Code))"
$r = Invoke-Api GET '/rest/v1/bills?select=id' 'not-a-jwt'
Check 'invalid JWT rejected' ($r.Code -eq 401) "($($r.Code))"
CheckRows 'student 1 bills' '/rest/v1/bills?select=id' $tokens[1] 1
CheckRows 'student 1 students' '/rest/v1/students?select=id' $tokens[1] 1
CheckRows 'student 1 unpublished grades' '/rest/v1/grades?select=score' $tokens[1] 0
CheckRows 'student 2 enrollments' '/rest/v1/class_enrollments?select=id' $tokens[2] 2
CheckRows 'lecturer 4 bills' '/rest/v1/bills?select=id' $tokens[4] 0
CheckRows 'lecturer 4 grades' '/rest/v1/grades?select=score' $tokens[4] 1
CheckRows 'admin bills' '/rest/v1/bills?select=id' $tokens[6] 2

$r = Invoke-Api PATCH "/rest/v1/profiles?id=eq.$(& $uuid 1)" $tokens[1] '{"role":"admin"}'
Check 'student cannot escalate role' ($r.Code -in 401, 403) "($($r.Code) $($r.Body))"
$r = Invoke-Api POST '/rest/v1/rpc/decide_study_plan' $tokens[1] (@{ target_plan = (& $uuid 53); decision = 'approved' } | ConvertTo-Json)
Check 'student cannot approve KRS' ($r.Code -eq 403) "($($r.Code) $($r.Body))"
$r = Invoke-Api POST '/rest/v1/rpc/apply_verified_payment' $tokens[1] '{}'
Check 'student cannot call service-only payment RPC' ($r.Code -in 401, 403, 404) "($($r.Code))"
$r = Invoke-Api GET '/rest/v1/profiles?select=id' $tokens[6] -headers @{ 'Accept-Profile' = 'campus_private' }
Check 'campus_private schema not exposed' ($r.Code -eq 406) "($($r.Code))"
$r = Invoke-Api POST '/rest/v1/rpc/mark_notifications_read' $tokens[1] '{}'
Check 'student marks own inbox read' ($r.Code -eq 200 -and $r.Body.Trim() -eq '1') "($($r.Code) $($r.Body))"
$r = Invoke-Api POST '/rest/v1/rpc/decide_study_plan' $tokens[6] (@{ target_plan = (& $uuid 53); decision = 'approved' } | ConvertTo-Json)
Check 'admin approves KRS over HTTP' ($r.Code -in 200, 204) "($($r.Code) $($r.Body))"
$r = Invoke-Api POST '/rest/v1/rpc/decide_study_plan' $tokens[6] (@{ target_plan = (& $uuid 54); decision = 'approved' } | ConvertTo-Json)
Check 'last seat enforced over HTTP' ($r.Code -eq 400 -and $r.Body -match 'class_full') "($($r.Code) $($r.Body))"

# Storage HTTP: private buckets are reachable only through the backend (service role).
$pdf = [Text.Encoding]::ASCII.GetBytes("%PDF-1.4`n% KampusOne stage 3 fixture`n")
$object = "$(& $uuid 1)/$(& $uuid 93)/$([guid]::NewGuid()).pdf"
$r = Invoke-Api POST "/storage/v1/object/campus-submissions/$object" $tokens[1] $pdf -contentType 'application/pdf'
Check 'student direct upload blocked' ($r.Code -in 400, 403) "($($r.Code) $($r.Body))"
$r = Invoke-Api POST "/storage/v1/object/campus-submissions/$object" $service $pdf -contentType 'application/pdf' -key $service
Check 'backend upload with service role' ($r.Code -eq 200) "($($r.Code) $($r.Body))"
$r = Invoke-Api GET "/storage/v1/object/authenticated/campus-submissions/$object" $tokens[1]
Check 'student direct download blocked' ($r.Code -in 400, 403, 404) "($($r.Code))"
$r = Invoke-Api GET "/storage/v1/object/public/campus-submissions/$object" $null
Check 'public URL blocked on private bucket' ($r.Code -in 400, 403, 404) "($($r.Code))"
$r = Invoke-Api POST '/storage/v1/bucket' $tokens[1] '{"id":"rogue","name":"rogue","public":true}'
Check 'student cannot create bucket' ($r.Code -in 400, 403) "($($r.Code))"
$r = Invoke-Api POST "/storage/v1/object/campus-issued/$(& $uuid 1)/x.txt" $service ([Text.Encoding]::ASCII.GetBytes('text')) -contentType 'text/plain' -key $service
Check 'issued bucket rejects non-PDF MIME' ($r.Code -in 400, 415) "($($r.Code) $($r.Body))"
$sign = Invoke-Api POST "/storage/v1/object/sign/campus-submissions/$object" $service '{"expiresIn":60}' -key $service
Check 'backend issues signed URL' ($sign.Code -eq 200) "($($sign.Code) $($sign.Body))"
if ($sign.Code -eq 200) {
  $signed = (ConvertFrom-Json $sign.Body).signedURL
  $r = Invoke-Api GET "/storage/v1$signed" $null
  Check 'signed URL downloads object' ($r.Code -eq 200) "($($r.Code))"
  $tampered = $signed -replace 'token=[^&]+', 'token=invalid'
  $r = Invoke-Api GET "/storage/v1$tampered" $null
  Check 'tampered signed URL rejected' ($r.Code -in 400, 401, 403) "($($r.Code))"
}

if ($failures -gt 0) { "FAIL native HTTP suite: $failures check(s) failed"; exit 1 }
'PASS native HTTP suite'
