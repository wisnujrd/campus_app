# Live check of the Flutter e-learning adapter, its RPCs and the Storage policies against the
# LOCAL Supabase stack. Creates two lecturers and two students with one random password (never
# printed or stored) and a temporary course with two classes in the active semester: X taught
# by lecturer A with both students, Y taught by lecturer B with student B only. Runs
# test/integration/supabase_learning_local_test.dart, then deletes everything again: Storage
# objects through the Storage API (SQL deletes are blocked there), rows as postgres inside the
# local database container (audit rows and notices are append-only for the service role), and
# the Auth users. Seed data is not touched.
#   powershell -File supabase/tests/learning_local.ps1
$ErrorActionPreference = 'Stop'
# A new shell may not see a CLI installed later (for example through scoop).
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + [Environment]::GetEnvironmentVariable('Path', 'Machine')
$root = if ($PSScriptRoot) { Split-Path -Parent (Split-Path -Parent $PSScriptRoot) } else { (Get-Location).Path }
$container = 'supabase_db_kampusone-local'
$status = @{}
# The CLI may print telemetry warnings on stderr; they must not stop the script.
$ErrorActionPreference = 'Continue'
Push-Location $root
# The Supabase CLI on PATH (for example from scoop), else the project's npm copy.
if (Get-Command supabase -ErrorAction SilentlyContinue) { $lines = supabase status -o env 2>$null }
else { $lines = npx.cmd --no-install supabase status -o env 2>$null }
$lines | ForEach-Object { if ($_ -match '^([A-Z_]+)="?(.*?)"?$') { $status[$Matches[1]] = $Matches[2] } }
Pop-Location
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

function Invoke-Sql($sql) {
  $sql | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'A SQL step failed.' }
}

$headers = @{ apikey = $service; Authorization = "Bearer $service" }
$minimal = $headers + @{ Prefer = 'return=minimal' }
$program = '00000000-0000-4000-8000-000000000011'  # Teknik Informatika from the seed
$semester = '00000000-0000-4000-8000-000000000013' # the active semester from the seed
$buckets = "'campus-materials','campus-assignments','campus-submissions'"
$password = [Convert]::ToBase64String((1..24 | ForEach-Object { [byte](Get-Random -Max 256) }))
$tag = [guid]::NewGuid().ToString('N').Substring(0, 8)
$accounts = [ordered]@{ LA = 'lecturer'; LB = 'lecturer'; SA = 'student'; SB = 'student' }
$created = [ordered]@{}
$course = [guid]::NewGuid().ToString(); $classX = [guid]::NewGuid().ToString(); $classY = [guid]::NewGuid().ToString()
$code = 1
try {
  foreach ($who in $accounts.Keys) {
    $email = "lrn-$tag-$($who.ToLower())@kampusone.invalid"
    $body = @{ email = $email; password = $password; email_confirm = $true } | ConvertTo-Json
    $user = Invoke-RestMethod -Method Post -Uri "$api/auth/v1/admin/users" -Headers $headers -Body $body -ContentType 'application/json'
    $created[$who] = $user.id
    $row = @{ id = $user.id; full_name = "Uji E-Learning $who"; role = $accounts[$who]; active = $true } | ConvertTo-Json
    Invoke-RestMethod -Method Post -Uri "$api/rest/v1/profiles" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    if ($accounts[$who] -eq 'lecturer') {
      $row = @{ id = $user.id; program_id = $program; nidn = "LRN-$tag-$who" } | ConvertTo-Json
      Invoke-RestMethod -Method Post -Uri "$api/rest/v1/lecturers" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    } else {
      $row = @{ id = $user.id; program_id = $program; nim = "LRN-$tag-$who"; entry_year = 2025 } | ConvertTo-Json
      Invoke-RestMethod -Method Post -Uri "$api/rest/v1/students" -Headers $minimal -Body $row -ContentType 'application/json' | Out-Null
    }
    Set-Item "env:KAMPUSONE_LRN_${who}_EMAIL" $email
  }
  $la = $created['LA']; $lb = $created['LB']; $sa = $created['SA']; $sb = $created['SB']
  # An approved study plan per student, one plan item and enrollment per class taken.
  Invoke-Sql @"
begin;
insert into public.courses(id,code,name,credits) values('$course','LRN-$tag','Uji E-Learning',2);
insert into public.course_classes(id,course_id,semester_id,section,capacity)
  values('$classX','$course','$semester','A',40),('$classY','$course','$semester','B',40);
insert into public.class_lecturers(class_id,lecturer_id) values('$classX','$la'),('$classY','$lb');
with plans as (
  insert into public.study_plans(student_id,semester_id,status,max_credits)
  values('$sa','$semester','approved',24),('$sb','$semester','approved',24)
  returning id,student_id
), items as (
  insert into public.study_plan_items(plan_id,student_id,semester_id,class_id)
  select p.id,p.student_id,'$semester',t.class_id from plans p
  join (values('$sa'::uuid,'$classX'::uuid),('$sb'::uuid,'$classX'::uuid),('$sb'::uuid,'$classY'::uuid)) t(student_id,class_id)
    on t.student_id=p.student_id
  returning id,student_id,class_id
)
insert into public.class_enrollments(plan_item_id,student_id,class_id) select id,student_id,class_id from items;
commit;
"@
  "Temporary accounts created: $($created.Count), classes: 2, enrollments: 3"

  $env:KAMPUSONE_LOCAL_URL = $api
  $env:KAMPUSONE_LOCAL_KEY = $publishable
  $env:KAMPUSONE_LRN_PASSWORD = $password
  $env:KAMPUSONE_LRN_CLASS_X = $classX
  $env:KAMPUSONE_LRN_CLASS_Y = $classY
  $env:KAMPUSONE_LRN_CODE = "LRN-$tag"
  Push-Location $root
  try { & $flutter test --no-pub test/integration/supabase_learning_local_test.dart -r expanded; $code = $LASTEXITCODE }
  finally { Pop-Location }
} finally {
  foreach ($name in @('KAMPUSONE_LOCAL_URL', 'KAMPUSONE_LOCAL_KEY', 'KAMPUSONE_LRN_PASSWORD', 'KAMPUSONE_LRN_CLASS_X', 'KAMPUSONE_LRN_CLASS_Y', 'KAMPUSONE_LRN_CODE') + ($accounts.Keys | ForEach-Object { "KAMPUSONE_LRN_${_}_EMAIL" })) {
    Remove-Item "env:$name" -ErrorAction SilentlyContinue
  }
  $password = $null
  $ids = "'{$(@($created.Values) -join ',')}'::uuid[]"
  $classes = "'{$classX,$classY}'::uuid[]"
  $objects = "storage.objects where bucket_id in ($buckets) and (left(name,36) in ('$classX','$classY') or owner_id = any(($ids)::text[]))"
  # Storage first: the objects of the temporary classes and accounts, one API call per object.
  $removed = 0
  foreach ($line in @(docker exec $container psql -U postgres -d postgres -At -F '|' -c "select bucket_id, name from $objects")) {
    if (-not $line) { continue }
    $bucket, $name = $line -split '\|', 2
    Invoke-RestMethod -Method Delete -Uri "$api/storage/v1/object/$bucket/$name" -Headers $headers | Out-Null
    $removed++
  }
  "Storage objects removed: $removed"
  try {
    Invoke-Sql @"
begin;
delete from public.notifications where recipient_id = any($ids);
delete from public.audit_logs where actor_id = any($ids);
delete from public.learning_progress where class_id = any($classes);
delete from public.assignment_submissions where class_id = any($classes);
delete from public.learning_materials where class_id = any($classes);
delete from public.assignments where class_id = any($classes);
delete from public.class_announcements where class_id = any($classes);
delete from public.attachment_objects where owner_id = any($ids);
delete from public.class_meetings where class_id = any($classes);
delete from public.class_enrollments where class_id = any($classes) or student_id = any($ids);
delete from public.study_plan_items where class_id = any($classes) or student_id = any($ids);
delete from public.study_plans where student_id = any($ids);
delete from public.class_lecturers where class_id = any($classes);
delete from public.course_classes where id = any($classes);
delete from public.courses where id = '$course';
delete from public.lecturers where id = any($ids);
delete from public.students where id = any($ids);
delete from public.profiles where id = any($ids);
commit;
"@
    foreach ($id in $created.Values) {
      Invoke-RestMethod -Method Delete -Uri "$api/auth/v1/admin/users/$id" -Headers $headers | Out-Null
    }
  } catch { 'Cleanup step failed; see the counts below.'; $code = 1 }
  $left = @"
select (select count(*) from public.profiles where id = any($ids))
  + (select count(*) from auth.users where id = any($ids))
  + (select count(*) from public.courses where id = '$course')
  + (select count(*) from public.course_classes where id = any($classes))
  + (select count(*) from public.study_plans where student_id = any($ids))
  + (select count(*) from public.class_enrollments where class_id = any($classes))
  + (select count(*) from public.learning_materials where class_id = any($classes))
  + (select count(*) from public.assignments where class_id = any($classes))
  + (select count(*) from public.assignment_submissions where class_id = any($classes))
  + (select count(*) from public.attachment_objects where owner_id = any($ids))
  + (select count(*) from public.notifications where recipient_id = any($ids))
  + (select count(*) from public.audit_logs where actor_id = any($ids));
"@ | docker exec -i $container psql -U postgres -d postgres -At
  $stored = docker exec $container psql -U postgres -d postgres -At -c "select count(*) from $objects"
  "Cleanup: $left rows left (expected 0)"
  "Storage: $stored objects left (expected 0)"
  if ($left -ne '0' -or $stored -ne '0') { $code = 1 }
}
exit $code
