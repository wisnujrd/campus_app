# Two-connection KRS contention check for the disposable local Supabase stack.
# Requires a freshly seeded local DB (supabase db reset --local). Class 034 has one seat left;
# connection A approves plan 053 and holds its transaction, connection B approves plan 054.
#   powershell -File supabase/tests/native_contention.ps1 -Outcome commit    # B must fail with class_full
#   powershell -File supabase/tests/native_contention.ps1 -Outcome rollback  # B must take the seat
param([ValidateSet('commit', 'rollback')][string]$Outcome = 'commit', [int]$HoldSeconds = 6)
$ErrorActionPreference = 'Continue'  # psql writes expected errors to stderr
$container = 'supabase_db_kampusone-local'
$admin = '00000000-0000-4000-8000-000000000006'
$uuid = { param($n) '00000000-0000-4000-8000-' + $n.ToString().PadLeft(12, '0') }
$prefix = "begin; set local role authenticated; select set_config('request.jwt.claim.sub','$admin',true);"

$a = "$prefix select public.decide_study_plan('$(& $uuid 53)','approved'); select pg_sleep($HoldSeconds); $Outcome;"
$b = "$prefix select clock_timestamp(); select public.decide_study_plan('$(& $uuid 54)','approved'); select clock_timestamp(); commit;"

$jobA = Start-Job -ScriptBlock { param($c, $s) $s | docker exec -i $c psql -U postgres -d postgres -v ON_ERROR_STOP=1 -At 2>&1 | ForEach-Object { "$_" } } -ArgumentList $container, $a
Start-Sleep -Seconds 2
$watch = [Diagnostics.Stopwatch]::StartNew()
$outB = $b | docker exec -i $container psql -U postgres -d postgres -v ON_ERROR_STOP=1 -At 2>&1 | ForEach-Object { "$_" }
$watch.Stop()
$outA = Receive-Job $jobA -Wait; Remove-Job $jobA

$roster = docker exec $container psql -U postgres -d postgres -At -c "select count(*) from public.class_enrollments where class_id='$(& $uuid 34)'"
$plans = docker exec $container psql -U postgres -d postgres -At -c "select right(id::text,3)||'='||status from public.study_plans where id in ('$(& $uuid 53)','$(& $uuid 54)') order by id"

"A ($Outcome): " + ($outA -join ' | ')
"B waited {0:N1}s: " -f $watch.Elapsed.TotalSeconds + ($outB -join ' | ')
"roster class 034: $roster"
"plans: " + ($plans -join ', ')

$bFull = ($outB -join ' ') -match 'class_full'
$ok = if ($Outcome -eq 'commit') {
  $bFull -and $roster -eq '1' -and ($plans -join ',') -eq '053=approved,054=submitted'
} else {
  -not $bFull -and $roster -eq '1' -and ($plans -join ',') -eq '053=submitted,054=approved'
}
$ok = $ok -and $watch.Elapsed.TotalSeconds -ge ($HoldSeconds - 3)
if ($ok) { "PASS contention $Outcome" } else { "FAIL contention $Outcome"; exit 1 }
