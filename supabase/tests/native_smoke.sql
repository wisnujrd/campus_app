-- Run against the disposable local Supabase stack after seed.sql.
-- psql -v ON_ERROR_STOP=1 -f supabase/tests/native_smoke.sql
begin;

set local role anon;
do $$
begin
  begin
    perform 1 from public.profiles;
    raise exception 'anonymous profile access unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
end
$$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',true);
do $$
begin
  assert (select count(*) from public.bills) = 1, 'student bill isolation';
  assert (select count(*) from public.students) = 1, 'student profile isolation';
  assert (select count(*) from public.grades) = 0, 'unpublished grade access';
  assert (select count(*) from public.learning_materials) = 1, 'draft material access';
  assert (select count(*) from public.letter_requests) = 1, 'letter isolation';
  begin
    perform public.decide_study_plan('00000000-0000-4000-8000-000000000053','approved');
    raise exception 'student approval unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
end
$$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000004',true);
do $$
begin
  assert (select count(*) from public.bills) = 0, 'lecturer bill isolation';
  assert (select count(*) from public.grades) = 1, 'lecturer class isolation';
end
$$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000006',true);
select public.decide_study_plan('00000000-0000-4000-8000-000000000053','approved');
do $$
begin
  assert (select count(*) from public.class_enrollments
    where class_id='00000000-0000-4000-8000-000000000034') = 1, 'KRS roster update';
  begin
    perform public.decide_study_plan('00000000-0000-4000-8000-000000000054','approved');
    raise exception 'approval bypassed the last-seat constraint';
  exception when check_violation then
    if SQLERRM <> 'class_full' then raise; end if;
  end;
end
$$;
rollback;
