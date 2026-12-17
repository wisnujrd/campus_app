const assert = require('node:assert/strict');
const { execFileSync, spawn } = require('node:child_process');

const args = ['exec', '-i', process.env.KAMPUSONE_LOCAL_DB_CONTAINER || 'supabase_db_kampusone-local', 'psql',
  '-U', 'postgres', '-d', 'postgres', '-XAt', '-v', 'ON_ERROR_STOP=1'];
const id = (n) => '00000000-0000-4000-8000-' + String(n).padStart(12, '0');
const uuid = (n) => "'" + id(n) + "'";

function sql(statement) {
  return execFileSync('docker', args, {
    input: statement, encoding: 'utf8', timeout: 20000,
    stdio: ['pipe', 'pipe', 'pipe'],
  }).trim();
}

function session() {
  const child = spawn('docker', args, { stdio: ['pipe', 'pipe', 'pipe'] });
  let output = '';
  let errors = '';
  child.stdout.setEncoding('utf8').on('data', (data) => { output += data; });
  child.stderr.setEncoding('utf8').on('data', (data) => { errors += data; });
  child.stdin.on('error', () => {});
  const done = new Promise((resolve) => {
    child.on('close', (code) => resolve({ code, output, errors }));
  });
  return { child, done, output: () => output };
}

async function waitFor(condition, label) {
  for (let attempt = 0; attempt < 50; attempt++) {
    if (condition()) return;
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('Timed out waiting for ' + label);
}

async function compete(name, actor, first, second, expectedError, { rollback = false, secondResult = /success/ } = {}) {
  const a = session();
  const b = session();
  try {
    const prefix = 'begin; set local statement_timeout=15000; ' + actor;
    a.child.stdin.write(prefix + first + "\nselect 'first_ready';\n");
    await waitFor(() => a.output().includes('first_ready'), name + ' first transaction');
    b.child.stdin.end(prefix + "set local application_name='kampusone_contention';" +
      second + (rollback ? '\nrollback;\n' : '\ncommit;\n'));
    await waitFor(() => sql("select exists(select 1 from pg_stat_activity where " +
      "application_name='kampusone_contention' and wait_event_type='Lock');") === 't',
    name + ' second transaction lock');
    a.child.stdin.end(rollback ? 'rollback;\n' : 'commit;\n');
    const [resultA, resultB] = await Promise.all([a.done, b.done]);
    assert.equal(resultA.code, 0, name + ' first commit failed');
    if (expectedError) {
      assert.notEqual(resultB.code, 0, name + ' second call should fail');
      assert.ok(resultB.errors.includes(expectedError), resultB.errors.trim());
    } else {
      assert.equal(resultB.code, 0, name + ' idempotent replay should succeed');
      assert.match(resultB.output, secondResult);
    }
  } finally {
    for (const connection of [a, b]) {
      if (!connection.child.stdin.writableEnded) connection.child.stdin.end('rollback;\n');
    }
  }
}

async function main() {
  assert.equal(sql(`select count(*) from public.study_plans where id in
    (${uuid(53)},${uuid(54)}) and status='submitted';`), '2', 'Requires fresh seed');
  const admin = "set local role authenticated; set local request.jwt.claim.sub='" + id(6) + "';";
  await compete('KRS rollback', admin,
    `select public.decide_study_plan(${uuid(53)},'approved');`,
    `select public.decide_study_plan(${uuid(54)},'approved');
      select count(*) from public.class_enrollments where class_id=${uuid(34)} and student_id=${uuid(2)};`,
    null, { rollback: true, secondResult: /^1$/m });
  assert.equal(sql(`select count(*) from public.class_enrollments where class_id=${uuid(34)};`), '0');
  console.log('PASS KRS contention after first transaction rollback');
  await compete('KRS', admin,
    `select public.decide_study_plan(${uuid(53)},'approved');`,
    `select public.decide_study_plan(${uuid(54)},'approved');`, 'class_full');
  assert.equal(sql(`select string_agg(status::text,',' order by id)
    from public.study_plans where id in (${uuid(53)},${uuid(54)});`), 'approved,submitted');
  assert.equal(sql(`select count(*) from public.class_enrollments where class_id=${uuid(34)};`), '1');
  assert.equal(sql(`select count(*) from public.study_plan_approvals
    where plan_id in (${uuid(53)},${uuid(54)});`), '1');
  console.log('PASS KRS two connections, last seat, rollback and consistent roster/history');

  sql(`insert into public.attendance_sessions
    (id,meeting_id,class_id,opened_by,starts_at,ends_at,latitude,longitude,radius_m)
    values (${uuid(201)},${uuid(41)},${uuid(31)},${uuid(4)},now(),now()+interval '5 minutes',-6.2,106.8,100);`);
  const backend = 'set local role service_role;';
  const attendance = `select public.record_verified_attendance(
    ${uuid(201)},${uuid(2)},0,-6.2,106.8);`;
  await compete('attendance', backend, attendance, attendance, 'attendance_records_meeting_id_enrollment_id_key');
  assert.equal(sql(`select count(*) from public.attendance_records where session_id=${uuid(201)};`), '1');
  console.log('PASS attendance two connections, one record');

  sql(`insert into public.payments(id,bill_id,amount_rp,method,checkout_key,expires_at)
    values (${uuid(202)},${uuid(101)},5500000,'va',${uuid(203)},now()+interval '5 minutes');`);
  const settle = `select public.apply_verified_payment(${uuid(202)},'native-contention','success');`;
  await compete('payment', backend, settle, settle);
  assert.equal(sql("select count(*) from campus_private.gateway_events where event_key='native-contention';"), '1');
  assert.equal(sql(`select count(*) from public.bills where id=${uuid(101)}
    and amount_rp=5500000 and paid_at is not null;`), '1');
  console.log('PASS payment two connections, event idempotency and bill settlement');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
