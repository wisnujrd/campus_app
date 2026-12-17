// Business-rule regression in PGlite or in a rollback-only local Supabase session.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const root = path.resolve(__dirname, '..', '..');
const supabase = path.join(root, 'supabase');
const id = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;

async function run() {
  const native = process.argv.includes('--native');
  let db;
  if (native) {
    const { Client } = require(process.env.KAMPUSONE_TEST_PG || 'pg');
    const url = new URL(process.env.KAMPUSONE_LOCAL_DB_URL);
    assert.ok(['127.0.0.1', 'localhost'].includes(url.hostname) &&
      ['54322','46222'].includes(url.port) && url.pathname === '/postgres', 'Expected local Supabase DB');
    db = new Client({ connectionString: url.href });
    await db.connect();
    await db.query('begin');
    await db.query("set local statement_timeout='15s'");
  } else {
    const { PGlite } = require(process.env.KAMPUSONE_PGLITE || '@electric-sql/pglite');
    db = new PGlite();
  }
  const exec = (sql) => native ? db.query(sql) : db.exec(sql);
  const one = async (sql, params) => (await db.query(sql, params)).rows[0];
  const count = async (table) => (await one(`select count(*)::int as n from ${table}`)).n;
  async function statement(sql, params) {
    if (!native) return db.query(sql, params);
    await db.query('savepoint test_statement');
    try {
      return await db.query(sql, params);
    } catch (error) {
      await db.query('rollback to savepoint test_statement');
      throw error;
    } finally {
      await db.query('release savepoint test_statement');
    }
  }
  async function as(role, uid, fn) {
    await exec(`set role ${role}`);
    await statement("select set_config('request.jwt.claim.sub',$1,false)", [uid || '']);
    try { return await fn(); } finally { await exec('reset role'); }
  }
  async function rejects(sql, params, code) {
    await assert.rejects(() => statement(sql, params), (e) => e.code === code);
  }

  try {
    if (!native) {
      // The native mode uses managed Auth and Storage schemas instead of these stubs.
      await exec(`
      create role anon nologin;
      create role authenticated nologin;
      create role service_role nologin bypassrls;
      create schema auth;
      create table auth.users(id uuid primary key,aud text,role text,email text unique,
        instance_id uuid, confirmation_token text, recovery_token text, email_change_token_new text, email_change text,
        email_change_token_current text, phone_change text, phone_change_token text, reauthentication_token text,
        created_at timestamptz, updated_at timestamptz, raw_app_meta_data jsonb, raw_user_meta_data jsonb);
      create function auth.uid() returns uuid language sql stable
        as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
      grant usage on schema auth to anon,authenticated,service_role;
      create schema storage;
      create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
      create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text references storage.buckets(id),name text);
      alter table storage.objects enable row level security;
      grant usage on schema storage to anon,authenticated;
      grant select,insert on storage.objects to anon,authenticated;
      create policy permissive_fixture on storage.objects for all to anon,authenticated using(true) with check(true);
      `);
      const migrations = fs.readdirSync(path.join(supabase,'migrations')).filter((p) => p.endsWith('.sql')).sort();
      for (const file of migrations) {
        await exec(fs.readFileSync(path.join(supabase,'migrations',file),'utf8'));
        console.log('PASS migration',file);
      }
      await exec(fs.readFileSync(path.join(supabase,'seed.sql'),'utf8'));
    }
    assert.equal(await count('public.students'),3);
    assert.equal(await count('public.class_enrollments'),3);
    const unsecured = await one(`
      select count(*)::int as n from pg_class c join pg_namespace n on n.oid=c.relnamespace
      where n.nspname='public' and c.relkind='r' and not c.relrowsecurity`);
    assert.equal(unsecured.n,0);
    console.log('PASS seed and RLS coverage');
    if (!native) {
      await exec(fs.readFileSync(path.join(__dirname,'native_smoke.sql'),'utf8'));
      console.log('PASS portable native SQL assertions on PGlite');
    }

    await as('anon', null, async () => {
      await rejects('select * from public.profiles', [], '42501');
      await rejects('select public.mark_notifications_read()', [], '42501');
      assert.equal(await count('storage.objects'),0);
    });

    await as('authenticated',id(1),async () => {
      assert.equal(await count('public.bills'),1);
      assert.equal(await count('public.students'),1);
      assert.equal(await count('public.class_enrollments'),1);
      assert.equal(await count('public.learning_materials'),1);
      assert.equal(await count('public.grades'),0); // unpublished component
      assert.equal(await count('public.final_grades'),0);
      assert.equal(await count('public.letter_requests'),1);
      assert.equal(await count('public.notifications'),1);
      assert.equal((await one('select public.mark_notifications_read((select id from public.notifications limit 1)) as n')).n,1);
      assert.equal((await one('select public.mark_notifications_read() as n')).n,0);
      await rejects("update public.profiles set role='admin'",[],'42501');
      await rejects("select public.decide_study_plan($1,'approved')",[id(53)],'42501');
      await rejects("select public.transition_letter($1,'issued')",[id(111)],'23514');
      await rejects("select public.apply_verified_payment($1,'unauthorized','success')",[id(103)],'42501');
      await rejects("insert into storage.objects(bucket_id,name) values('campus-submissions','denied')",[],'42501');
    });
    await as('authenticated',id(2),async () => {
      assert.equal(await count('public.class_enrollments'),2);
      assert.equal(await count('public.payments'),1);
      assert.equal(await count('public.final_grades'),1);
      assert.equal(await count('public.letter_requests'),1);
      await rejects("select public.transition_letter($1,'cancelled')",[id(111)],'42501');
    });
    await as('authenticated',id(4),async () => {
      assert.equal(await count('public.bills'),0);
      assert.equal(await count('public.grade_components'),2);
      assert.equal(await count('public.grades'),1);
      assert.equal(await count('public.learning_materials'),2);
      assert.equal(await count('public.final_grades'),0);
      assert.equal(await count('public.letter_requests'),0);
      await rejects("select public.decide_study_plan($1,'approved')",[id(53)],'42501');
    });
    await as('authenticated',id(5),async () => {
      assert.equal(await count('public.students'),1);
      assert.equal(await count('public.class_enrollments'),1);
      assert.equal(await count('public.grades'),1);
      assert.equal(await count('public.learning_materials'),0);
    });
    await statement('update public.profiles set active=false where id=$1',[id(3)]);
    await as('authenticated',id(3),async () => {
      assert.equal(await count('public.courses'),0);
      assert.equal(await count('public.profiles'),0);
      await rejects('select public.mark_notifications_read()',[],'42501');
    });
    await statement("insert into storage.objects(bucket_id,name) values('campus-submissions','private.pdf')");
    await as('authenticated',id(1),async () => assert.equal(await count('storage.objects'),0));
    console.log('PASS anonymous, owner, roster, draft, storage and privilege boundaries');

    await as('authenticated',id(6),async () => {
      assert.equal(await count('public.bills'),2);
      assert.equal(await count('public.grades'),0);
      await rejects("update public.study_plans set status='approved'",[],'42501');
    });
    await statement('update public.study_plans set max_credits=1 where id=$1',[id(53)]);
    await as('authenticated',id(6),async () => {
      await assert.rejects(() => statement("select public.decide_study_plan($1,'approved')",[id(53)]), /credit_limit/);
    });
    await statement('update public.study_plans set max_credits=9 where id=$1',[id(53)]);
    await statement("update public.study_plans set status='submitted' where id=$1",[id(55)]);
    await as('authenticated',id(6),async () => {
      await assert.rejects(() => statement("select public.decide_study_plan($1,'approved')",[id(55)]), /empty_plan/);
    });
    await statement('insert into public.course_prerequisites(course_id,prerequisite_id) values($1,$2)',[id(24),id(21)]);
    await as('authenticated',id(6),async () => {
      await assert.rejects(() => statement("select public.decide_study_plan($1,'approved')",[id(53)]), /prerequisite_missing/);
    });
    await statement('delete from public.course_prerequisites where course_id=$1',[id(24)]);
    await statement(`insert into public.course_classes(id,course_id,semester_id,section,capacity)
      values($1,$2,$3,'TEST',10)`,[id(151),id(22),id(14)]);
    await statement('insert into public.class_lecturers(class_id,lecturer_id) values($1,$2)',[id(151),id(5)]);
    await statement(`insert into public.class_schedules(class_id,room_id,weekday,starts_at,ends_at)
      values($1,$2,5,'08:30','10:00')`,[id(151),id(15)]);
    await statement(`insert into public.study_plan_items(id,plan_id,student_id,semester_id,class_id)
      values($1,$2,$3,$4,$5)`,[id(152),id(53),id(1),id(14),id(151)]);
    await as('authenticated',id(6),async () => {
      await assert.rejects(() => statement("select public.decide_study_plan($1,'approved')",[id(53)]), /schedule_conflict/);
    });
    await statement('delete from public.study_plan_items where id=$1',[id(152)]);
    assert.equal((await one('select status from public.study_plans where id=$1',[id(53)])).status,'submitted');
    assert.equal((await one('select count(*)::int as n from public.study_plan_approvals where plan_id=$1',[id(53)])).n,0);
    await as('authenticated',id(6),async () => {
      await statement("select public.decide_study_plan($1,'approved')",[id(53)]);
      await rejects("select public.decide_study_plan($1,'approved')",[id(53)],'23514');
      await assert.rejects(() => statement("select public.decide_study_plan($1,'approved')",[id(54)]), /class_full/);
      await statement("select public.decide_study_plan($1,'revision_required','Update schedule')",[id(54)]);
      await statement("select public.transition_letter($1,'review')",[id(111)]);
      await statement("select public.transition_letter($1,'approved')",[id(111)]);
      await statement("select public.transition_letter($1,'issued')",[id(111)]);
      await rejects("update public.payments set status='success'",[],'42501');
    });
    assert.equal((await one('select count(*)::int as n from public.class_enrollments where class_id=$1',[id(34)])).n,1);
    await as('authenticated',id(1),async () => assert.equal(await count('public.issued_letters'),1));
    await as('authenticated',id(2),async () => assert.equal(await count('public.issued_letters'),0));
    await statement(`insert into public.letter_requests(id,student_id,type_code,purpose,extra)
      values($1,$2,'active','Fixture','Fixture')`,[id(161),id(2)]);
    await as('authenticated',id(2),async () => {
      await statement("select public.transition_letter($1,'submitted')",[id(161)]);
    });
    await as('authenticated',id(6),async () => {
      await statement("select public.transition_letter($1,'review')",[id(161)]);
      await statement("select public.transition_letter($1,'revision','Add evidence')",[id(161)]);
    });
    await as('authenticated',id(2),async () => {
      await statement("select public.transition_letter($1,'submitted')",[id(161)]);
    });
    await as('authenticated',id(6),async () => {
      await statement("select public.transition_letter($1,'review')",[id(161)]);
      await statement("select public.transition_letter($1,'rejected','Missing evidence')",[id(161)]);
      await rejects("select public.transition_letter($1,'rejected','Replay')",[id(161)],'23514');
    });
    assert.equal((await one('select count(*)::int as n from public.letter_status_history where request_id=$1',[id(161)])).n,6);
    assert.equal((await one('select count(*)::int as n from public.notifications where entity_id=$1 and recipient_id=$2',[id(161),id(2)])).n,6);
    await rejects("insert into public.study_plan_items(plan_id,student_id,semester_id,class_id) values($1,$2,$3,$4)",
      [id(55),id(3),id(14),id(31)],'23503');
    await rejects("insert into public.grades(enrollment_id,component_id,class_id,score) values($1,$2,$3,101)",
      [id(72),id(81),id(31)],'23514');
    await rejects("insert into public.grades(enrollment_id,component_id,class_id,score) values($1,$2,$3,92)",
      [id(72),id(80),id(31)],'23503');
    await rejects("update public.grades set score=90 where enrollment_id=$1",[id(73)],'23514');
    await rejects("insert into public.grade_publications(class_id,lecturer_id) values($1,$2)",[id(31),id(4)],'23514');
    console.log('PASS KRS capacity, duplicate replay, foreign keys, grade lock and letter workflow');

    await statement(`insert into public.attachment_objects(id,owner_id,bucket,object_path,filename,media_type,size_bytes)
      values($1,$2,'campus-submissions','fixture/demo.pdf','demo.pdf','application/pdf',100)`,[id(141),id(1)]);
    const submit = 'insert into public.assignment_submissions(assignment_id,enrollment_id,class_id,attachment_id) values($1,$2,$3,$4)';
    await statement("update public.assignments set due_at=now()-interval '1 day' where id=$1",[id(93)]);
    await rejects(submit,[id(93),id(71),id(31),id(141)],'23514');
    await statement("update public.assignments set due_at=now()+interval '1 day' where id=$1",[id(93)]);
    await rejects(submit,[id(93),id(72),id(31),id(141)],'23514');
    await statement(submit,[id(93),id(71),id(31),id(141)]);
    await statement("update public.assignment_submissions set submitted_at=submitted_at+interval '1 second'");
    await rejects('update public.assignment_submissions set score=101,graded_at=now()',[],'23514');
    await statement("update public.assignment_submissions set score=98,feedback='Good work',graded_at=now()");
    await rejects("update public.assignment_submissions set submitted_at=submitted_at+interval '1 second'",[],'23514');
    await as('authenticated',id(2),async () => assert.equal(await count('public.assignment_submissions'),0));
    await as('authenticated',id(4),async () => assert.equal(await count('public.assignment_submissions'),1));
    await as('authenticated',id(5),async () => assert.equal(await count('public.assignment_submissions'),0));
    await statement('insert into public.learning_progress(material_id,enrollment_id,class_id) values($1,$2,$3)',[id(91),id(71),id(31)]);
    await as('authenticated',id(1),async () => {
      assert.equal(await count('public.learning_progress'),1);
      assert.equal((await one('select feedback from public.assignment_submissions')).feedback,'Good work');
    });
    await as('authenticated',id(2),async () => assert.equal(await count('public.learning_progress'),0));
    console.log('PASS attachment ownership, assignment maximum, grade lock and submission isolation');

    await as('service_role',null,async () => {
      await statement("insert into public.payments(id,bill_id,amount_rp,method,checkout_key,expires_at) values($1,$2,5500000,'va',$3,now()+interval '15 min')",[id(121),id(101),id(122)]);
      await rejects("insert into public.payments(id,bill_id,amount_rp,method,checkout_key,expires_at) values($1,$2,5500000,'va',$3,now()+interval '15 min')",[id(124),id(101),id(125)],'23505');
      await rejects("update public.bills set amount_rp=99 where id=$1",[id(101)],'23503');
      await rejects("update public.payments set status='success' where id=$1",[id(121)],'42501');
      await statement("select public.apply_verified_payment($1,'fixture-success','success')",[id(121)]);
      await statement("select public.apply_verified_payment($1,'fixture-success','success')",[id(121)]);
      await rejects("select public.apply_verified_payment($1,'fixture-success','cancelled')",[id(121)],'23514');
    });
    assert.ok((await one("select paid_at from public.bills where id=$1",[id(101)])).paid_at);
    assert.equal((await one("select count(*)::int as n from public.notifications where entity_id=$1",[id(121)])).n,1);
    await statement(`insert into public.bills(id,student_id,semester_id,amount_rp,due_on)
      values($1,$2,$3,5500000,current_date)`,[id(153),id(3),id(14)]);
    for (const [i, status] of ['failed','cancelled','expired'].entries()) {
      const payment = id(154+i);
      const expired = status === 'expired';
      await statement(`insert into public.payments(id,bill_id,amount_rp,method,checkout_key,created_at,expires_at)
        values($1,$2,5500000,'va',$3,now()-interval '1 day',
          case when $4::boolean then now()-interval '1 hour' else now()+interval '1 hour' end)`,
      [payment,id(153),id(157+i),expired]);
      await as('service_role',null,async () => {
        await statement('select public.apply_verified_payment($1,$2,$3)',[payment,'fixture-'+status,status]);
      });
      assert.equal((await one('select status from public.payments where id=$1',[payment])).status,status);
    }
    assert.equal((await one('select paid_at from public.bills where id=$1',[id(153)])).paid_at,null);
    console.log('PASS payments amount FK, duplicate live checkout and verified idempotency');

    await statement(`insert into public.attendance_sessions(id,meeting_id,class_id,opened_by,starts_at,ends_at,latitude,longitude,radius_m)
      values($1,$2,$3,$4,clock_timestamp()-interval '1 second',clock_timestamp()+interval '10 minutes',-6.2,106.8,100)`,[id(131),id(41),id(31),id(4)]);
    await as('service_role',null,async () => {
      const attest = (student,slot,lat,lon) => [id(131),id(student),slot,lat,lon];
      const call = 'select public.record_verified_attendance($1,$2,$3,$4,$5)';
      await assert.rejects(() => statement(call,[id(94),id(2),0,-6.2,106.8]), /session_inactive/);
      await rejects(call,attest(2,-1,-6.2,106.8),'23514');
      await rejects(call,attest(3,0,-6.2,106.8),'42501');
      await rejects(call,attest(2,0,-7,106.8),'23514');
      await statement(call,attest(2,0,-6.2,106.8));
      await rejects(call,attest(2,0,-6.2,106.8),'23505');
    });
    console.log('PASS attendance slot, class, geofence and uniqueness');

    await statement(`insert into public.grades(enrollment_id,component_id,class_id,score)
      values($1,$2,$5,85),($3,$2,$5,90),($3,$4,$5,70)`,[id(71),id(82),id(72),id(81),id(31)]);
    const results=JSON.stringify([71,72].map((n)=>({enrollment_id:id(n),grade_point:3.7,passed:true})));
    await as('service_role',null,async () => {
      await rejects("select public.publish_verified_grades($1,$2,$3::jsonb)",[id(31),id(5),results],'42501');
      assert.equal((await one("select public.publish_verified_grades($1,$2,$3::jsonb) as n",[id(31),id(4),results])).n,2);
    });
    await as('authenticated',id(1),async () => {
      assert.equal(await count('public.final_grades'),1);
      assert.equal(Number((await one('select final_score from public.final_grades')).final_score),88);
    });
    console.log('PASS atomic grade publication, weighting and student scope');

    if(process.argv.includes('--catalog')) {
      const {rows:columns}=await db.query(`select table_schema,table_name,column_name,data_type,udt_name,is_nullable,column_default
        from information_schema.columns where table_schema in ('public','campus_private')
        order by table_schema,table_name,ordinal_position`);
      const {rows:constraints}=await db.query(`select n.nspname as schema,c.relname as table,pg_get_constraintdef(k.oid) as definition,
        fn.nspname as foreign_schema,fc.relname as foreign_table,k.contype
        from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
        left join pg_class fc on fc.oid=k.confrelid left join pg_namespace fn on fn.oid=fc.relnamespace
        where n.nspname in ('public','campus_private') order by n.nspname,c.relname,k.conname`);
      fs.writeFileSync(path.join(os.tmpdir(),'kampusone-stage3-catalog.json'),JSON.stringify({columns,constraints},null,2)+'\n');
    }
    console.log('PASS PostgreSQL foundation smoke suite');
  } finally {
    if (native) {
      try { await db.query('rollback'); } finally { await db.end(); }
    } else {
      await db.close();
    }
  }
}

run().catch((error) => { console.error(error); process.exitCode = 1; });
