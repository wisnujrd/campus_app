const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { randomUUID } = require('node:crypto');

const root = 'http://127.0.0.1:54321';
const fixture = (n) => '00000000-0000-4000-8000-' + String(n).padStart(12, '0');
const uid = /^[0-9a-f-]{36}$/i;
const testEmail = (name) => name + '-' + randomUUID() + '@kampusone.invalid';
const password = () => randomUUID() + randomUUID().slice(0, 16);

function sql(statement) {
  return execFileSync('docker', [
    'exec', '-i', 'supabase_db_kampusone-local', 'psql', '-U', 'postgres',
    '-d', 'postgres', '-XAt', '-v', 'ON_ERROR_STOP=1',
  ], { input: statement, encoding: 'utf8', stdio: ['pipe', 'pipe', 'inherit'] }).trim();
}

async function main() {
  const cli = process.platform === 'win32' ? 'cmd.exe' : 'npx';
  const args = process.platform === 'win32'
    ? ['/d', '/c', 'npx --no-install supabase status -o json']
    : ['--no-install', 'supabase', 'status', '-o', 'json'];
  const status = JSON.parse(execFileSync(cli, args, {
    encoding: 'utf8', env: { ...process.env, DO_NOT_TRACK: '1' },
  }));
  assert.match(status.API_URL, /^http:\/\/(127\.0\.0\.1|localhost):54321\/?$/);
  const service = status.SERVICE_ROLE_KEY;
  const anon = status.ANON_KEY;
  async function http(path, token, method, body) {
    return fetch(root + path, {
      method,
      headers: { apikey: token === service ? service : anon, Authorization: 'Bearer ' + token,
        'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(15000),
    });
  }
  async function expect(response, code, label) {
    assert.equal(response.status, code, label + ' HTTP ' + response.status);
    return response.status === 204 ? undefined : response.json();
  }
  const login = (email, password, code = 200) => http('/auth/v1/token?grant_type=password',
    anon, 'POST', { email, password }).then((response) => expect(response, code, 'login'));
  const invoke = (session, body, code = 200) => http('/functions/v1/campus-accounts',
    session?.access_token ?? anon, 'POST', body).then((response) => expect(response, code, 'campus-accounts'));
  const accounts = [];
  async function makeAuth(email, passwordValue) {
    const user = await expect(await http('/auth/v1/admin/users', service, 'POST', {
      email, password: passwordValue, email_confirm: true,
    }), 200, 'create test actor');
    assert.match(user.id, uid);
    accounts.push(user.id);
    return user.id;
  }
  const requests = [];
  const academic = { room:null, course:null, cls:null, conflict:null, conflictRoom:null, plan:null, spare:null, term:null };
  try {
    const adminEmail = testEmail('4a-admin');
    const adminPassword = password();
    const adminId = await makeAuth(adminEmail, adminPassword);
    sql(`insert into public.profiles(id,full_name,role) values('${adminId}','Stage 4A Admin','admin');`);
    const admin = await login(adminEmail, adminPassword);
    await login(adminEmail, password(), 400);
    const orphanEmail = testEmail('4a-unprofiled');
    const orphanPassword = password();
    await makeAuth(orphanEmail, orphanPassword);
    const orphan = await login(orphanEmail, orphanPassword);
    assert.deepEqual(await expect(await http('/rest/v1/profiles',orphan.access_token,'GET'),200,'orphan RLS'),[]);
    const make = (role) => {
      const requestId = randomUUID();
      requests.push(requestId);
      return {
        operation: 'create', requestId, role, email: testEmail('4a-' + role),
        password: password(), name: 'Stage 4A ' + role, program: fixture(11),
        identifier: randomUUID().slice(0, 20), cohort: role === 'student' ? 2024 : null,
      };
    };
    const studentForm = make('student');
    const lecturerForm = make('lecturer');
    await invoke(null, studentForm, 401);
    await invoke(orphan, studentForm, 403);
    const studentId = (await invoke(admin, studentForm)).id;
    const lecturerId = (await invoke(admin, lecturerForm)).id;
    assert.match(studentId, uid);
    assert.match(lecturerId, uid);
    assert.equal((await invoke(admin, studentForm)).id, studentId);
    const student = await login(studentForm.email, studentForm.password);
    const lecturer = await login(lecturerForm.email, lecturerForm.password);
    for (const [session, role, table] of [
      [student, 'student', 'students'], [lecturer, 'lecturer', 'lecturers'],
    ]) {
      const [profile] = await expect(await http('/rest/v1/profiles?id=eq.' + session.user.id,
        session.access_token, 'GET'), 200, 'self profile');
      assert.equal(profile.role, role);
      const academic = await expect(await http('/rest/v1/' + table + '?id=eq.' + session.user.id,
        session.access_token, 'GET'), 200, 'academic identity');
      assert.equal(academic.length, 1);
      await invoke(session, make('student'), 403);
    }
    await invoke(admin, { ...make('student'), email: studentForm.email }, 409);
    await invoke(admin, { ...make('student'), role: 'admin' }, 400);
    await invoke(admin, { ...make('lecturer'), active: true }, 400);
    const partial = { ...make('student'), identifier: studentForm.identifier };
    await invoke(admin, partial, 409);
    const incomplete = await login(partial.email, partial.password);
    assert.deepEqual(await expect(await http('/rest/v1/students',incomplete.access_token,'GET'),200,'partial RLS'),[]);
    const recovered = await invoke(admin, { ...partial, identifier: randomUUID().slice(0, 20) });
    assert.equal(recovered.id, incomplete.user.id);
    await invoke(admin, { operation: 'edit', id: lecturerId, name: 'Edited lecturer',
      program: fixture(11), identifier: lecturerForm.identifier, cohort: null });
    assert.equal(sql(`select full_name from public.profiles where id='${lecturerId}';`), 'Edited lecturer');
    await invoke(admin, { operation: 'status', id: studentId, active: false });
    assert.deepEqual(await expect(await http('/rest/v1/profiles',student.access_token,'GET'),200,'disabled RLS'),[]);
    await invoke(admin, { operation: 'status', id: studentId, active: true });
    const policy = { term: fixture(13), max_sks: 99, opens_at: null, closes_at: null, change_deadline: null, pass_score: 60 };
    await expect(await http('/rest/v1/rpc/set_academic_policy', student.access_token,'POST',policy),403,'policy authorization');
    await expect(await http('/rest/v1/rpc/set_academic_policy', admin.access_token,'POST',policy),400,'policy validation');
    console.log('PASS Auth, account role, idempotency, duplicate handling, partial recovery, status, and policy guards');

    if (process.argv.includes('--academic')) {
      const rpc = async (session, name, body, code = 200) =>
        expect(await http('/rest/v1/rpc/' + name, session.access_token, 'POST', body), code, name);
      const master = (entity, fields, operation = 'create', target = null) => ({
        entity, operation, target, fields,
      });
      const unique = randomUUID().slice(0,8);
      await rpc(student,'write_academic_master',master('rooms',{code:unique,name:'Fixture room'}),403);
      academic.room = await rpc(admin,'write_academic_master',master('rooms',{code:unique,name:'Fixture room'}));
      academic.course = await rpc(admin,'write_academic_master',master('courses',{
        code:'TEST-' + unique,name:'Stage 4B Academic Fixture',credits:3,
      }));
      await rpc(admin,'write_academic_master',master('courses',{name:'Stage 4B Course'},'edit',academic.course));
      academic.term = await rpc(admin,'write_academic_master',master('semesters',{
        academic_year_id:fixture(12),code:'test-' + unique,starts_on:'2027-04-01',ends_on:'2027-05-01',
      }));
      await rpc(admin,'set_academic_policy',{...policy,term:academic.term,max_sks:12},204);
      await rpc(admin,'set_grade_scale',{term:academic.term,a_min:89,a_minus_min:82},204);
      const [configuration] = await expect(await http('/rest/v1/academic_policies?semester_id=eq.' + academic.term,
        student.access_token,'GET'),200,'academic policy');
      assert.equal(configuration.max_credits,12);
      assert.equal(configuration.a_score,89);
      academic.spare = await rpc(admin,'write_academic_master',master('course_classes',{
        course_id:academic.course,semester_id:academic.term,section:unique,capacity:2,
      }));
      await rpc(admin,'write_academic_master',master('course_classes',{},'delete',academic.spare));
      assert.equal(sql(`select count(*) from public.grade_components where class_id='${academic.spare}';`),'0');
      const get = (session, path) => http('/rest/v1/' + path,session.access_token,'GET')
        .then((response)=>expect(response,200,'read academic data'));
      academic.cls = await rpc(admin,'create_planned_class',{
        details:{course_id:academic.course,semester_id:fixture(13),section:unique,capacity:1},
        room:academic.room,first_on:'2026-12-14',day_of_week:5,begins:'10:00',finishes:'11:00',
        agendas:[{topic:'First'},{topic:'Second',meeting_date:'2026-12-24'}],
      });
      let meetings = await get(admin,'class_meetings?class_id=eq.'+academic.cls+'&order=number');
      assert.deepEqual(meetings.map(x=>x.meeting_date),['2026-12-18','2026-12-24']);
      const changed = {target:meetings[1].id,scheduled_on:'2026-12-26',title:'Updated',summary:'Agenda'};
      await rpc(lecturer,'update_class_meeting',changed,403);
      await rpc(admin,'update_class_meeting',changed,204);
      meetings = await get(admin,'class_meetings?class_id=eq.'+academic.cls+'&order=number');
      assert.equal(meetings[1].id,changed.target);
      assert.equal(meetings[1].meeting_date,'2026-12-26');
      assert.equal(meetings[1].topic,'Updated');
      assert.deepEqual(await get(student,'course_classes?id=eq.'+academic.cls),[]);
      await rpc(student,'change_my_study_plan',{target_class:academic.cls,operation:'add'},400);
      await rpc(admin,'write_academic_relation',{
        entity:'class_lecturers',link:true,parent:academic.cls,child:lecturerId,
      },403);
      const proposal = {command:'propose',target:academic.cls,teacher:lecturerId};
      const racing = await Promise.all([1,2].map(() => http('/rest/v1/rpc/change_lecturer_assignment',
        admin.access_token,'POST',proposal)));
      assert.equal(racing.filter(r => r.ok).length,1);
      let assignment = await racing.find(r => r.ok).json();
      academic.conflictRoom = await rpc(admin,'write_academic_master',master('rooms',{
        code:'OV-'+unique,name:'Overlap fixture room',
      }));
      academic.conflict = await rpc(admin,'create_planned_class',{
        details:{course_id:academic.course,semester_id:fixture(13),section:unique+'-overlap',capacity:1},
        room:academic.conflictRoom,first_on:'2026-12-18',day_of_week:5,begins:'10:00',finishes:'11:00',
        agendas:[{}],
      });
      await rpc(lecturer,'lecturer_assignment_candidates',{target:academic.conflict},403);
      const candidates = await rpc(admin,'lecturer_assignment_candidates',{target:academic.conflict});
      assert.equal(candidates.find(c => c.id === lecturerId).conflict,true);
      const conflicting = await http('/rest/v1/rpc/change_lecturer_assignment',admin.access_token,'POST',
        {...proposal,target:academic.conflict});
      assert.equal((await conflicting.json()).message,'lecturer_schedule_conflict');
      assert.deepEqual(await get(lecturer,'class_enrollments?class_id=eq.'+academic.cls),[]);
      assert.deepEqual(await get(student,'lecturer_assignments'),[]);
      await rpc(lecturer,'change_lecturer_assignment',{command:'reject',target:assignment},400);
      await rpc(lecturer,'change_lecturer_assignment',{command:'reject',target:assignment,reason:'First reason'});
      await rpc(admin,'change_lecturer_assignment',{command:'approve_rejection',target:assignment});
      assignment = await rpc(admin,'change_lecturer_assignment',proposal);
      await rpc(lecturer,'change_lecturer_assignment',{command:'reject',target:assignment,reason:'Second reason'});
      await rpc(admin,'change_lecturer_assignment',{command:'return_rejection',target:assignment,reason:'Confirm again'});
      assert.deepEqual(await get(student,'course_classes?id=eq.'+academic.cls),[]);
      const inbox = await rpc(lecturer,'lecturer_assignment_overview',{});
      assert.equal(inbox.find(x=>x.id===assignment).events[1].note,'Second reason');
      await rpc(lecturer,'change_lecturer_assignment',{command:'accept',target:assignment});
      assert.equal((await get(student,'course_classes?id=eq.'+academic.cls)).length,1);
      console.log('PASS planned class, date/agenda management, rejection workflow, history and KRS acceptance gate');
      assert.equal(await rpc(student,'class_seat_usage',{target_class:academic.cls}),0);
      await rpc(student,'change_my_study_plan',{target_class:academic.cls,operation:'add'});
      await rpc(student,'change_my_study_plan',{target_class:academic.cls,operation:'remove'});
      academic.plan = await rpc(student,'change_my_study_plan',{target_class:academic.cls,operation:'add'});
      await rpc(student,'change_my_study_plan',{target_class:null,operation:'submit'});
      const decision = { target_plan:academic.plan,decision:'approved' };
      await rpc(lecturer,'decide_study_plan',decision,403);
      await rpc(admin,'decide_study_plan',decision,204);
      assert.equal(await rpc(student,'class_seat_usage',{target_class:academic.cls}),1);
      const [enrollment] = await get(student,'class_enrollments?class_id=eq.' + academic.cls);
      assert.equal(enrollment.student_id,studentId);
      assert.equal((await get(lecturer,'class_enrollments?class_id=eq.' + academic.cls)).length,1);
      assert.equal((await get(student,'notifications?entity_id=eq.' + academic.plan)).length,1);
      const components = await get(lecturer,'grade_components?class_id=eq.' + academic.cls);
      assert.equal(components.length,3);
      const update = {
        target_class:academic.cls, operation:'score', target_enrollment:enrollment.id,
        target_component:components[0].id,score_value:90,
      };
      await rpc(student,'change_class_grades',update,403);
      await rpc(admin,'change_class_grades',update,403);
      await rpc(lecturer,'change_class_grades',{...update,score_value:101},400);
      for (const component of components) {
        await rpc(lecturer,'change_class_grades',{...update,target_component:component.id},204);
      }
      assert.deepEqual(await get(student,'final_grades?class_id=eq.' + academic.cls),[]);
      await rpc(lecturer,'change_class_grades',{target_class:academic.cls,operation:'publish'},204);
      const [grade] = await get(student,'final_grades?class_id=eq.' + academic.cls);
      assert.equal(grade.grade_point,4);
      assert.equal(grade.final_score,90);
      assert.equal((await get(student,'notifications?entity_id=eq.' + academic.cls)).length,1);
      await rpc(lecturer,'change_class_grades',update,400);
      await rpc(admin,'write_academic_master',master('course_classes',{},'delete',academic.cls),409);
      console.log('PASS academic master CRUD, KRS, seat count, roster, grade publication and locks');
      if (process.argv.includes('--learning')) {
        const strangerForm = make('student');
        await invoke(admin, strangerForm);
        const stranger = await login(strangerForm.email, strangerForm.password);
        await require('./stage4_learning.cjs')({ root, anon, service, academic, teacher:lecturer,
          student, stranger, admin, rpc, enrollment:enrollment.id, fixture, get, sql });
      }
    }

    if (process.argv[2]) {
      const flutter = process.argv[2];
      const flutterArgs = ['test', '--no-pub', 'test/stage4_local_auth_test.dart'];
      const env = { ...process.env, KAMPUSONE_TEST_API: root, KAMPUSONE_TEST_ANON: anon,
        KAMPUSONE_TEST_CLASS: academic.cls ?? '',
        KAMPUSONE_TEST_ACCOUNTS: JSON.stringify([
          [studentForm.email, studentForm.password, 'student'],
          [lecturerForm.email, lecturerForm.password, 'lecturer'],
          [adminEmail, adminPassword, 'admin'],
        ]) };
      if (process.platform === 'win32') {
        execFileSync('powershell.exe', ['-NoProfile', '-Command',
          '& $env:KAMPUSONE_TEST_FLUTTER test --no-pub test/stage4_local_auth_test.dart; exit $LASTEXITCODE'],
        { env: { ...env, KAMPUSONE_TEST_FLUTTER: flutter }, stdio: 'inherit' });
      } else {
        execFileSync(flutter, flutterArgs, { env, stdio: 'inherit' });
      }
      if (process.argv.includes('--learning')) {
        const args = ['test','--no-pub','test/integration/supabase_learning_local_test.dart'];
        const learningEnv = { ...env, KAMPUSONE_TEST_LEARNING_DART:'1' };
        if (process.platform === 'win32') {
          execFileSync('powershell.exe',['-NoProfile','-Command',
            '& $env:KAMPUSONE_TEST_FLUTTER test --no-pub test/integration/supabase_learning_local_test.dart; exit $LASTEXITCODE'],
          {env:{...learningEnv,KAMPUSONE_TEST_FLUTTER:flutter},stdio:'inherit'});
        } else {
          execFileSync(flutter,args,{env:learningEnv,stdio:'inherit'});
        }
      }
      if (process.argv.includes('--browser')) {
        Object.assign(process.env, {
          KAMPUSONE_TEST_ACCOUNTS: env.KAMPUSONE_TEST_ACCOUNTS,
          KAMPUSONE_TEST_ANON: anon,
          KAMPUSONE_TEST_CLASS: academic.cls,
        });
        const { runBrowser } = require('./stage4_browser.cjs');
        if (process.env.KAMPUSONE_TEST_BROWSER_ADMIN_ONLY === '1') {
          await runBrowser(2);
        } else {
          await runBrowser();
          if (process.env.KAMPUSONE_TEST_ASSIGNMENTS === '1') {
            await runBrowser(1);
            await runBrowser(2);
          }
        }
      }
    }
  } finally {
    const requestList = requests.map((id) => "'" + id + "'").join(',') || "''";
    const actors = accounts.map((id) => "'" + id + "'::uuid").join(',') || 'null::uuid';
    assert.ok(Object.values(academic).every((value)=>value===null||uid.test(value)));
    const key = (name) => academic[name] ? "'" + academic[name] + "'::uuid" : 'null::uuid';
    if (academic.cls && process.argv.includes('--learning')) {
      const paths = sql(`select coalesce(json_agg(json_build_object('bucket',bucket_id,'path',name)),'[]')
        from storage.objects where bucket_id in ('campus-materials','campus-assignments','campus-submissions')
          and name like '${academic.cls}/%';`);
      for (const {bucket,path} of JSON.parse(paths)) {
        await expect(await http('/storage/v1/object/'+bucket, service, 'DELETE', {prefixes:[path]}),200,'remove fixture object');
      }
    }
    sql(`begin;
      create temp table stage4_cleanup as select id from auth.users
      where id in (${actors}) or raw_app_meta_data->>'campus_request' in (${requestList});
      delete from public.notifications where recipient_id in (select id from stage4_cleanup)
        or entity_id in (${key('plan')},${key('cls')});
      delete from public.final_grades where class_id=${key('cls')};
      delete from public.grade_publications where class_id=${key('cls')};
      delete from public.grades where class_id=${key('cls')};
      delete from public.grade_components where class_id in (${key('cls')},${key('conflict')});
      delete from public.assignment_submissions where class_id=${key('cls')};
      delete from public.learning_progress where class_id=${key('cls')};
      delete from public.learning_materials where class_id=${key('cls')};
      update public.assignments set attachment_id=null where class_id=${key('cls')};
      delete from public.attachment_objects where learning_class_id=${key('cls')};
      delete from public.assignments where class_id=${key('cls')};
      delete from public.class_announcements where class_id=${key('cls')};
      delete from public.class_enrollments where class_id=${key('cls')};
      delete from public.study_plan_items where plan_id=${key('plan')};
      delete from public.study_plan_approvals where plan_id=${key('plan')};
      delete from public.study_plans where student_id in (select id from stage4_cleanup);
      delete from public.notifications where entity_id in (select id from public.lecturer_assignments where class_id=${key('cls')});
      delete from public.lecturer_assignment_events where assignment_id in (select id from public.lecturer_assignments where class_id=${key('cls')});
      delete from public.lecturer_assignments where class_id=${key('cls')};
      delete from public.class_meetings where class_id in (${key('cls')},${key('conflict')});
      delete from public.class_schedules where class_id in (${key('cls')},${key('conflict')});
      delete from public.class_lecturers where class_id=${key('cls')};
      delete from public.course_classes where id in (${key('cls')},${key('conflict')});
      delete from public.course_classes where id=${key('spare')};
      delete from public.academic_policies where semester_id=${key('term')};
      delete from public.semesters where id=${key('term')};
      delete from public.courses where id=${key('course')};
      delete from public.rooms where id in (${key('room')},${key('conflictRoom')});
      delete from public.audit_logs where actor_id in (select id from stage4_cleanup)
        or entity_id in (select id from stage4_cleanup);
      delete from public.students where id in (select id from stage4_cleanup);
      delete from public.lecturers where id in (select id from stage4_cleanup);
      delete from public.profiles where id in (select id from stage4_cleanup);
      delete from auth.users where id in (select id from stage4_cleanup);
      commit;`);
  }
}

main().catch((error) => { console.error(error.message); process.exitCode = 1; });
