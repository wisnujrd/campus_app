# Live check of the E-Learning adapter, RPCs and private Storage flow against
# the LOCAL Supabase stack. Creates temporary lecturers, students and a class
# with one random password (never printed or stored), runs
# test/integration/supabase_elearning_local_test.dart, then deletes everything
# again. Requires `npx supabase functions serve` so campus-files is reachable.
#   powershell -File supabase/tests/elearning_local.ps1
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
$program = '00000000-0000-4000-8000-000000000011'  # Teknik Informatika from the seed
$semester = '00000000-0000-4000-8000-000000000013'  # active sm-5 from the seed
$course = '00000000-0000-4000-8000-000000000021'    # IF501 from the seed
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$class = [guid]::NewGuid().ToString()
$accounts = [ordered]@{ L1 = 'lecturer'; L2 = 'lecturer'; SA = 'student'; SB = 'student' }
$ids = @{}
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
    $email = "elearn-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created += $user.id
    $ids[$who] = $user.id
    Set-Item "env:KAMPUSONE_ELEARN_${who}_EMAIL" $email
  }
  $profileRows = ($accounts.Keys | ForEach-Object { "('$($ids[$_])','Uji E-Learning $_','$($accounts[$_])',true)" }) -join ",`n"
  $lecturerRows = (@('L1', 'L2') | ForEach-Object { "('$($ids[$_])','$program','TMP-$tag-$_')" }) -join ",`n"
  $studentRows = (@('SA', 'SB') | ForEach-Object { "('$($ids[$_])','$program','TMP-$tag-$_',2025)" }) -join ",`n"
  $setup = @"
begin;
insert into public.profiles(id,full_name,role,active) values
$profileRows;
insert into public.lecturers(id,program_id,nidn) values
$lecturerRows;
insert into public.students(id,program_id,nim,entry_year) values
$studentRows;
insert into public.course_classes(id,course_id,semester_id,section,capacity,reserved_seats,required)
values ('$class','$course','$semester','T$tag',10,0,true);
insert into public.class_lecturers(class_id,lecturer_id) values ('$class','$($ids['L1'])');
with p as (
  insert into public.study_plans(student_id,semester_id,status,max_credits)
  values ('$($ids['SA'])','$semester','approved',9) returning id, student_id, semester_id
), i as (
  insert into public.study_plan_items(plan_id,student_id,semester_id,class_id)
  select p.id, p.student_id, p.semester_id, '$class' from p
  returning id, student_id, class_id
)
insert into public.class_enrollments(plan_item_id,student_id,class_id)
select id, student_id, class_id from i;
commit;
"@
  $setup | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Could not create the temporary E-Learning class.' }
  'Temporary accounts created: 4, class: 1, enrollment: 1'

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_ELEARN_PASSWORD = $password
  $env:KAMPUSONE_ELEARN_CLASS = $class
  Push-Location $root
  try {
    & $flutter test --no-pub test/integration/supabase_elearning_local_test.dart -r expanded
    $code = $LASTEXITCODE
  } finally { Pop-Location }
} finally {
  $names = @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_ELEARN_PASSWORD', 'KAMPUSONE_ELEARN_CLASS') + ($accounts.Keys | ForEach-Object { "KAMPUSONE_ELEARN_${_}_EMAIL" })
  foreach ($name in $names) { Remove-Item "env:$name" -ErrorAction SilentlyContinue }
  $password = $null
  if ($created.Count) {
    $idsSql = "'{$($created -join ',')}'::uuid[]"
    $paths = & docker exec $container psql -U postgres -d postgres -At -F '|' -c "select bucket, object_path from public.attachment_objects where owner_id = any($idsSql)"
    foreach ($line in @($paths)) {
      if ($line -notmatch '^([^|]+)\|(.+)$') { continue }
      $bucket = $Matches[1]
      $escaped = (($Matches[2] -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
      try {
        Invoke-RestMethod -Method Delete -Uri "$api/storage/v1/object/$bucket/$escaped" -Headers $headers | Out-Null
      } catch { }
    }
    $cleanup = @"
begin;
delete from public.notifications where recipient_id = any($idsSql)
  or entity_id in (
    select id from public.learning_materials where class_id = '$class'
    union all select id from public.assignments where class_id = '$class'
    union all select id from public.class_announcements where class_id = '$class'
  );
delete from public.audit_logs where actor_id = any($idsSql)
  or entity_id in (
    select id from public.learning_materials where class_id = '$class'
    union all select id from public.assignments where class_id = '$class'
    union all select id from public.class_announcements where class_id = '$class'
  );
delete from public.assignment_submissions where class_id = '$class';
delete from public.learning_progress where class_id = '$class';
delete from public.learning_materials where class_id = '$class';
delete from public.assignments where class_id = '$class';
delete from public.class_announcements where class_id = '$class';
delete from public.attachment_objects where owner_id = any($idsSql);
delete from public.class_lecturers where class_id = '$class';
delete from public.class_enrollments where class_id = '$class';
delete from public.class_meetings where class_id = '$class';
delete from public.study_plan_items where class_id = '$class';
delete from public.study_plans where student_id = any($idsSql);
delete from public.course_classes where id = '$class';
delete from public.students where id = any($idsSql);
delete from public.lecturers where id = any($idsSql);
delete from public.profiles where id = any($idsSql);
commit;
"@
    $cleanup | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
    foreach ($id in $created) {
      try { Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null } catch { }
    }
    $left = & docker exec $container psql -U postgres -d postgres -At -c "select (select count(*) from public.learning_materials where class_id = '$class') + (select count(*) from public.assignments where class_id = '$class') + (select count(*) from public.class_announcements where class_id = '$class') + (select count(*) from public.assignment_submissions where class_id = '$class') + (select count(*) from public.learning_progress where class_id = '$class') + (select count(*) from public.attachment_objects where owner_id = any($idsSql)) + (select count(*) from public.course_classes where id = '$class') + (select count(*) from public.study_plans where student_id = any($idsSql)) + (select count(*) from public.profiles where id = any($idsSql)) + (select count(*) from auth.users where id = any($idsSql))"
    "Cleanup: $left rows left (expected 0)"
    if ($left -ne '0') { $code = 1 }
  }
}
exit $code
