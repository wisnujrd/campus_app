-- Native counterpart of local_check.cjs for the disposable local Supabase stack.
-- Uses the real anon/authenticated/service_role roles, auth.uid() and storage schema.
-- Everything runs in one transaction and rolls back, so the seed stays intact.
-- docker exec supabase_db_kampusone-local psql -U postgres -d postgres -v ON_ERROR_STOP=1 -f /tmp/native_full.sql
\set QUIET on
begin;

create function pg_temp.id(n int) returns uuid language sql immutable
as $$ select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;

create function pg_temp.eq(actual bigint, expected bigint, label text) returns void
language plpgsql as $$
begin
  if actual is distinct from expected then
    raise exception 'FAIL %: expected %, got %', label, expected, actual;
  end if;
end $$;

-- Runs sql and requires an error with the given SQLSTATE (and optional message).
create function pg_temp.rejects(sql text, code text, msg text default null) returns void
language plpgsql as $$
begin
  begin
    execute sql;
  exception when others then
    if SQLSTATE <> code or (msg is not null and SQLERRM <> msg) then
      raise exception 'FAIL rejects [%]: expected % %, got % %', sql, code, coalesce(msg,''), SQLSTATE, SQLERRM;
    end if;
    return;
  end;
  raise exception 'FAIL rejects [%]: statement succeeded', sql;
end $$;

create function pg_temp.n(rel text) returns bigint language plpgsql as $$
declare c bigint;
begin
  execute format('select count(*) from %s', rel) into c;
  return c;
end $$;

-- Seed and RLS coverage
select pg_temp.eq(pg_temp.n('public.students'), 3, 'seed students');
select pg_temp.eq(pg_temp.n('public.class_enrollments'), 3, 'seed enrollments');
select pg_temp.eq((select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind='r' and not c.relrowsecurity), 0, 'public tables without RLS');
select pg_temp.eq((select count(*) from storage.buckets where id like 'campus-%' and not public), 6, 'private campus buckets');
\echo PASS seed, RLS coverage and private buckets

-- Anonymous
set local role anon;
select pg_temp.rejects('select * from public.profiles', '42501');
select pg_temp.rejects('select public.mark_notifications_read()', '42501');
select pg_temp.eq(pg_temp.n('storage.objects'), 0, 'anon storage objects');
reset role;

-- Student 1
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(1)::text, true);
select pg_temp.eq(pg_temp.n('public.bills'), 1, 's1 bills');
select pg_temp.eq(pg_temp.n('public.students'), 1, 's1 students');
select pg_temp.eq(pg_temp.n('public.class_enrollments'), 1, 's1 enrollments');
select pg_temp.eq(pg_temp.n('public.learning_materials'), 1, 's1 materials');
select pg_temp.eq(pg_temp.n('public.grades'), 0, 's1 unpublished grades');
select pg_temp.eq(pg_temp.n('public.final_grades'), 0, 's1 final grades');
select pg_temp.eq(pg_temp.n('public.letter_requests'), 1, 's1 letters');
select pg_temp.eq(pg_temp.n('public.notifications'), 1, 's1 notifications');
select pg_temp.eq(public.mark_notifications_read((select id from public.notifications limit 1)), 1, 's1 mark one');
select pg_temp.eq(public.mark_notifications_read(), 0, 's1 mark all');
select pg_temp.rejects($$update public.profiles set role='admin'$$, '42501');
select pg_temp.rejects(format($$select public.decide_study_plan(%L,'approved')$$, pg_temp.id(53)), '42501');
select pg_temp.rejects(format($$select public.transition_letter(%L,'issued')$$, pg_temp.id(111)), '23514');
select pg_temp.rejects(format($$select public.apply_verified_payment(%L,'unauthorized','success')$$, pg_temp.id(103)), '42501');
select pg_temp.rejects($$insert into storage.objects(bucket_id,name) values('campus-submissions','denied')$$, '42501');
reset role;

-- Student 2
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(2)::text, true);
select pg_temp.eq(pg_temp.n('public.class_enrollments'), 2, 's2 enrollments');
select pg_temp.eq(pg_temp.n('public.payments'), 1, 's2 payments');
select pg_temp.eq(pg_temp.n('public.final_grades'), 1, 's2 final grades');
select pg_temp.eq(pg_temp.n('public.letter_requests'), 1, 's2 letters');
select pg_temp.rejects(format($$select public.transition_letter(%L,'cancelled')$$, pg_temp.id(111)), '42501');
reset role;

-- Lecturer 4
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(4)::text, true);
select pg_temp.eq(pg_temp.n('public.bills'), 0, 'l4 bills');
select pg_temp.eq(pg_temp.n('public.grade_components'), 2, 'l4 components');
select pg_temp.eq(pg_temp.n('public.grades'), 1, 'l4 grades');
select pg_temp.eq(pg_temp.n('public.learning_materials'), 2, 'l4 materials');
select pg_temp.eq(pg_temp.n('public.final_grades'), 0, 'l4 final grades');
select pg_temp.eq(pg_temp.n('public.letter_requests'), 0, 'l4 letters');
select pg_temp.rejects(format($$select public.decide_study_plan(%L,'approved')$$, pg_temp.id(53)), '42501');
reset role;

-- Lecturer 5
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(5)::text, true);
select pg_temp.eq(pg_temp.n('public.students'), 1, 'l5 students');
select pg_temp.eq(pg_temp.n('public.class_enrollments'), 1, 'l5 enrollments');
select pg_temp.eq(pg_temp.n('public.grades'), 1, 'l5 grades');
select pg_temp.eq(pg_temp.n('public.learning_materials'), 0, 'l5 materials');
reset role;

-- Inactive account
update public.profiles set active=false where id=pg_temp.id(3);
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(3)::text, true);
select pg_temp.eq(pg_temp.n('public.courses'), 0, 'inactive courses');
select pg_temp.eq(pg_temp.n('public.profiles'), 0, 'inactive profiles');
select pg_temp.rejects('select public.mark_notifications_read()', '42501');
reset role;

insert into storage.objects(bucket_id,name) values('campus-submissions','private.pdf');
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(1)::text, true);
select pg_temp.eq(pg_temp.n('storage.objects'), 0, 's1 private storage object');
reset role;
\echo PASS anonymous, owner, roster, draft, storage and privilege boundaries

-- Admin KRS and letters
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(6)::text, true);
select pg_temp.eq(pg_temp.n('public.bills'), 2, 'admin bills');
select pg_temp.eq(pg_temp.n('public.grades'), 0, 'admin grades');
select pg_temp.rejects($$update public.study_plans set status='approved'$$, '42501');
reset role;
update public.study_plans set max_credits=1 where id=pg_temp.id(53);
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(6)::text, true);
select pg_temp.rejects(format($$select public.decide_study_plan(%L,'approved')$$, pg_temp.id(53)), '23514', 'credit_limit');
reset role;
update public.study_plans set max_credits=9 where id=pg_temp.id(53);
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(6)::text, true);
select public.decide_study_plan(pg_temp.id(53),'approved') is null as approved_53;
select pg_temp.rejects(format($$select public.decide_study_plan(%L,'approved')$$, pg_temp.id(53)), '23514');
select pg_temp.rejects(format($$select public.decide_study_plan(%L,'approved')$$, pg_temp.id(54)), '23514', 'class_full');
select public.decide_study_plan(pg_temp.id(54),'revision_required','Update schedule') is null as revision_54;
select public.transition_letter(pg_temp.id(111),'review') is null as review;
select public.transition_letter(pg_temp.id(111),'approved') is null as approved;
select public.transition_letter(pg_temp.id(111),'issued') is null as issued;
select pg_temp.rejects($$update public.payments set status='success'$$, '42501');
reset role;
select pg_temp.eq((select count(*) from public.class_enrollments where class_id=pg_temp.id(34)), 1, 'last seat roster');
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(1)::text, true);
select pg_temp.eq(pg_temp.n('public.issued_letters'), 1, 's1 issued letters');
select set_config('request.jwt.claim.sub', pg_temp.id(2)::text, true);
select pg_temp.eq(pg_temp.n('public.issued_letters'), 0, 's2 issued letters');
reset role;
select pg_temp.rejects(format($$insert into public.study_plan_items(plan_id,student_id,semester_id,class_id) values(%L,%L,%L,%L)$$,
  pg_temp.id(55),pg_temp.id(3),pg_temp.id(14),pg_temp.id(31)), '23503');
select pg_temp.rejects(format($$insert into public.grades(enrollment_id,component_id,class_id,score) values(%L,%L,%L,101)$$,
  pg_temp.id(72),pg_temp.id(81),pg_temp.id(31)), '23514');
select pg_temp.rejects(format($$insert into public.grades(enrollment_id,component_id,class_id,score) values(%L,%L,%L,92)$$,
  pg_temp.id(72),pg_temp.id(80),pg_temp.id(31)), '23503');
select pg_temp.rejects(format($$update public.grades set score=90 where enrollment_id=%L$$, pg_temp.id(73)), '23514');
select pg_temp.rejects(format($$insert into public.grade_publications(class_id,lecturer_id) values(%L,%L)$$,
  pg_temp.id(31),pg_temp.id(4)), '23514');
\echo PASS KRS capacity, duplicate replay, foreign keys, grade lock and letter workflow

-- Assignments and attachments
insert into public.attachment_objects(id,owner_id,bucket,object_path,filename,media_type,size_bytes)
values(pg_temp.id(141),pg_temp.id(1),'campus-submissions','fixture/demo.pdf','demo.pdf','application/pdf',100);
update public.assignments set due_at=now()+interval '1 day' where id=pg_temp.id(93);
select pg_temp.rejects(format($$insert into public.assignment_submissions(assignment_id,enrollment_id,class_id,attachment_id) values(%L,%L,%L,%L)$$,
  pg_temp.id(93),pg_temp.id(72),pg_temp.id(31),pg_temp.id(141)), '23514');
insert into public.assignment_submissions(assignment_id,enrollment_id,class_id,attachment_id)
values(pg_temp.id(93),pg_temp.id(71),pg_temp.id(31),pg_temp.id(141));
select pg_temp.rejects('update public.assignment_submissions set score=101,graded_at=now()', '23514');
update public.assignment_submissions set score=98,graded_at=now();
select pg_temp.rejects($$update public.assignment_submissions set submitted_at=submitted_at+interval '1 second'$$, '23514');
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(2)::text, true);
select pg_temp.eq(pg_temp.n('public.assignment_submissions'), 0, 's2 submissions');
select set_config('request.jwt.claim.sub', pg_temp.id(4)::text, true);
select pg_temp.eq(pg_temp.n('public.assignment_submissions'), 1, 'l4 submissions');
select set_config('request.jwt.claim.sub', pg_temp.id(5)::text, true);
select pg_temp.eq(pg_temp.n('public.assignment_submissions'), 0, 'l5 submissions');
reset role;
\echo PASS attachment ownership, assignment maximum, grade lock and submission isolation

-- Payments through service_role
set local role service_role;
insert into public.payments(id,bill_id,amount_rp,method,checkout_key,expires_at)
values(pg_temp.id(121),pg_temp.id(101),5500000,'va',pg_temp.id(122),now()+interval '15 min');
select pg_temp.rejects(format($$insert into public.payments(id,bill_id,amount_rp,method,checkout_key,expires_at) values(%L,%L,5500000,'va',%L,now()+interval '15 min')$$,
  pg_temp.id(124),pg_temp.id(101),pg_temp.id(125)), '23505');
select pg_temp.rejects(format($$update public.bills set amount_rp=99 where id=%L$$, pg_temp.id(101)), '23503');
select pg_temp.rejects(format($$update public.payments set status='success' where id=%L$$, pg_temp.id(121)), '42501');
select public.apply_verified_payment(pg_temp.id(121),'fixture-success','success') is null as paid_once;
select public.apply_verified_payment(pg_temp.id(121),'fixture-success','success') is null as paid_replay;
select pg_temp.rejects(format($$select public.apply_verified_payment(%L,'fixture-success','cancelled')$$, pg_temp.id(121)), '23514');
reset role;
select pg_temp.eq((select count(*) from public.bills where id=pg_temp.id(101) and paid_at is not null), 1, 'bill paid');
select pg_temp.eq((select count(*) from public.notifications where entity_id=pg_temp.id(121)), 1, 'payment notification once');
\echo PASS payments amount FK, duplicate live checkout and verified idempotency

-- Attendance through service_role
insert into public.attendance_sessions(id,meeting_id,class_id,opened_by,starts_at,ends_at,latitude,longitude,radius_m)
values(pg_temp.id(131),pg_temp.id(41),pg_temp.id(31),pg_temp.id(4),now()-interval '1 second',now()+interval '10 minutes',-6.2,106.8,100);
set local role service_role;
select pg_temp.rejects(format('select public.record_verified_attendance(%L,%L,-1,-6.2,106.8)', pg_temp.id(131),pg_temp.id(2)), '23514');
select pg_temp.rejects(format('select public.record_verified_attendance(%L,%L,0,-6.2,106.8)', pg_temp.id(131),pg_temp.id(3)), '42501');
select pg_temp.rejects(format('select public.record_verified_attendance(%L,%L,0,-7,106.8)', pg_temp.id(131),pg_temp.id(2)), '23514');
select public.record_verified_attendance(pg_temp.id(131),pg_temp.id(2),0,-6.2,106.8) is not distinct from null as attended;
select pg_temp.rejects(format('select public.record_verified_attendance(%L,%L,0,-6.2,106.8)', pg_temp.id(131),pg_temp.id(2)), '23505');
reset role;
\echo PASS attendance slot, class, geofence and uniqueness

-- Grade publication through service_role
insert into public.grades(enrollment_id,component_id,class_id,score)
values(pg_temp.id(71),pg_temp.id(82),pg_temp.id(31),85),(pg_temp.id(72),pg_temp.id(82),pg_temp.id(31),90),
      (pg_temp.id(72),pg_temp.id(81),pg_temp.id(31),70);
set local role service_role;
select pg_temp.rejects(format($$select public.publish_verified_grades(%L,%L,%L::jsonb)$$, pg_temp.id(31),pg_temp.id(5),
  jsonb_build_array(jsonb_build_object('enrollment_id',pg_temp.id(71),'grade_point',3.7,'passed',true),
                    jsonb_build_object('enrollment_id',pg_temp.id(72),'grade_point',3.7,'passed',true))), '42501');
select pg_temp.eq(public.publish_verified_grades(pg_temp.id(31),pg_temp.id(4),
  jsonb_build_array(jsonb_build_object('enrollment_id',pg_temp.id(71),'grade_point',3.7,'passed',true),
                    jsonb_build_object('enrollment_id',pg_temp.id(72),'grade_point',3.7,'passed',true))), 2, 'published rows');
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub', pg_temp.id(1)::text, true);
select pg_temp.eq(pg_temp.n('public.final_grades'), 1, 's1 final grade visible');
select pg_temp.eq((select final_score from public.final_grades)::bigint, 88, 's1 weighted score');
reset role;
\echo PASS atomic grade publication, weighting and student scope

rollback;
\echo PASS native Supabase SQL suite (rolled back)
