begin;

alter table public.academic_policies
  add column a_score numeric(5,2) not null default 85,
  add column a_minus_score numeric(5,2) not null default 80,
  add constraint policy_grade_scale check (a_minus_score between 0 and a_score and a_score<=100);

create function public.set_grade_scale(term uuid, a_min numeric, a_minus_min numeric) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  insert into public.academic_policies(semester_id,a_score,a_minus_score)
  values(term,a_min,a_minus_min)
  on conflict (semester_id) do update set a_score=excluded.a_score,a_minus_score=excluded.a_minus_score;
  insert into public.audit_logs(actor_id,action,entity_id)
  values(campus_private.actor(),'academic_policy.grade_scale',term);
end
$$;

create function public.class_seat_usage(target_class uuid) returns integer
language sql stable security definer set search_path = '' as $$
  select c.reserved_seats + (select count(*)::integer from public.class_enrollments e where e.class_id=c.id)
  from public.course_classes c where c.id=target_class
    and (campus_private.is_admin() or campus_private.offering_visible(c.id))
$$;

create function public.change_my_study_plan(target_class uuid, operation text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  student uuid := campus_private.actor();
  term uuid;
  policy public.academic_policies%rowtype;
  plan public.study_plans%rowtype;
  observed timestamptz := clock_timestamp();
begin
  if coalesce(campus_private.actor_role()::text,'') <> 'student' then
    raise exception 'student_required' using errcode='42501';
  end if;
  if operation is null or operation not in ('add','remove','submit') then
    raise exception 'invalid_plan_operation' using errcode='22023';
  end if;
  lock table public.course_classes, public.class_schedules, public.course_prerequisites,
    public.courses, public.final_grades, public.study_plan_items,
    public.class_enrollments in share row exclusive mode;
  select id into term from public.semesters where active for share;
  if term is null then raise exception 'term_unavailable' using errcode='23514'; end if;
  select * into policy from public.academic_policies where semester_id=term for share;
  if observed<policy.submission_opens_at then
    raise exception 'submission_not_open' using errcode='23514';
  end if;
  insert into public.study_plans(student_id,semester_id,max_credits)
  values(student,term,coalesce(policy.max_credits,9)) on conflict (student_id,semester_id) do nothing;
  select * into strict plan from public.study_plans where student_id=student and semester_id=term for update;
  if plan.status not in ('draft','revision_required') then
    raise exception 'plan_locked' using errcode='23514';
  end if;
  if observed >= (case when plan.status='revision_required'
    then coalesce(policy.changes_close_at,policy.submission_closes_at)
    else policy.submission_closes_at end) then
    raise exception 'submission_closed' using errcode='23514';
  end if;
  if operation='remove' then
    delete from public.study_plan_items where plan_id=plan.id and class_id=target_class;
    update public.study_plans set updated_at=observed where id=plan.id;
    return plan.id;
  elsif operation='add' then
    insert into public.study_plan_items(plan_id,student_id,semester_id,class_id)
    values(plan.id,student,term,target_class) on conflict (plan_id,class_id) do nothing;
  elsif not exists (select 1 from public.study_plan_items where plan_id=plan.id) then
    raise exception 'empty_plan' using errcode='23514';
  end if;

  if exists (
    select 1 from public.study_plan_items i
    join public.course_classes c on c.id=i.class_id
    where i.plan_id=plan.id group by c.course_id having count(*)>1
  ) then raise exception 'duplicate_course' using errcode='23514'; end if;
  if (
    select sum(course.credits) from public.study_plan_items i
    join public.course_classes c on c.id=i.class_id join public.courses course on course.id=c.course_id
    where i.plan_id=plan.id
  ) > plan.max_credits then raise exception 'credit_limit' using errcode='23514'; end if;
  if exists (
    select 1 from public.study_plan_items i join public.course_classes c on c.id=i.class_id
    join public.course_prerequisites p on p.course_id=c.course_id where i.plan_id=plan.id
      and not exists (
        select 1 from public.final_grades g join public.class_enrollments e on e.id=g.enrollment_id
        join public.course_classes prior on prior.id=e.class_id
        where e.student_id=student and prior.course_id=p.prerequisite_id and g.passed
      )
  ) then raise exception 'prerequisite_missing' using errcode='23514'; end if;
  if exists (
    select 1 from public.study_plan_items i join public.course_classes c on c.id=i.class_id
    where i.plan_id=plan.id and (c.reserved_seats +
      (select count(*) from public.class_enrollments e where e.class_id=c.id))>=c.capacity
  ) then raise exception 'class_full' using errcode='23514'; end if;
  if exists (
    select 1 from public.study_plan_items i where i.plan_id=plan.id
    and not exists(select 1 from public.class_schedules s where s.class_id=i.class_id)
  ) then raise exception 'schedule_missing' using errcode='23514'; end if;
  if exists (
    select 1 from public.study_plan_items i join public.study_plan_items j on j.plan_id=i.plan_id and i.id<j.id
    join public.class_schedules s on s.class_id=i.class_id
    join public.class_schedules t on t.class_id=j.class_id and t.weekday=s.weekday
    where i.plan_id=plan.id and s.starts_at<t.ends_at and t.starts_at<s.ends_at
  ) then raise exception 'schedule_conflict' using errcode='23514'; end if;
  update public.study_plans set status=case when operation='submit'
    then 'submitted'::public.plan_status else plan.status end,updated_at=observed where id=plan.id;
  if operation='submit' then
    insert into public.notifications(recipient_id,category,event_key,entity_id,dedupe_key)
    select p.id,'academic','planSubmitted',plan.id,'plan-submitted:'||plan.id||':'||observed
    from public.profiles p where p.active and p.role='admin';
  end if;
  return plan.id;
end
$$;

create function public.change_class_grades(
  target_class uuid, operation text, weights jsonb default null,
  target_enrollment uuid default null, target_component uuid default null, score_value numeric default null
) returns void language plpgsql security definer set search_path = '' as $$
declare
  lecturer uuid := campus_private.actor();
  minimum_pass numeric;
  a_min numeric;
  a_minus_min numeric;
  result jsonb;
begin
  lock table public.course_classes, public.final_grades, public.class_enrollments
    in share row exclusive mode;
  perform 1 from public.course_classes where id=target_class for update;
  if not campus_private.teaches(target_class) then
    raise exception 'lecturer_not_assigned' using errcode='42501';
  end if;
  if exists (select 1 from public.grade_publications where class_id=target_class) then
    raise exception 'published_grades_locked' using errcode='23514';
  end if;
  if operation='weights' then
    if weights is null or jsonb_typeof(weights)<>'object'
      or not exists(select 1 from public.grade_components where class_id=target_class)
      or (select count(*) from jsonb_each(weights)) <>
         (select count(*) from public.grade_components where class_id=target_class)
      or exists (
        select 1 from jsonb_each_text(weights) j
        left join public.grade_components c on c.id::text=j.key and c.class_id=target_class
        where c.id is null or j.value is null or j.value !~ '^(0|[1-9][0-9]?|100)$'
      )
      or (select sum(value::integer) from jsonb_each_text(weights))<>100 then
      raise exception 'invalid_grade_weights' using errcode='23514';
    end if;
    update public.grade_components c set weight=j.value::integer
      from jsonb_each_text(weights) j where c.class_id=target_class and c.id::text=j.key;
  elsif operation='score' then
    insert into public.grades(enrollment_id,component_id,class_id,score)
    values(target_enrollment,target_component,target_class,score_value)
    on conflict (enrollment_id,component_id) do update set score=excluded.score;
  elsif operation='publish' then
    select coalesce(p.minimum_pass_score,60),coalesce(p.a_score,85),coalesce(p.a_minus_score,80)
    into minimum_pass,a_min,a_minus_min
    from public.course_classes c left join public.academic_policies p on p.semester_id=c.semester_id
    where c.id=target_class;
    select jsonb_agg(jsonb_build_object('enrollment_id',enrollment_id,'passed',final_score>=minimum_pass,
      'grade_point',case when final_score<minimum_pass then 0 when final_score>=a_min then 4
        when final_score>=a_minus_min then 3.7 else 3 end))
    into result from (
      select g.enrollment_id,round(sum(g.score*c.weight)/100,2) as final_score
      from public.grades g join public.grade_components c on c.id=g.component_id and c.class_id=g.class_id
      where g.class_id=target_class group by g.enrollment_id
    ) totals;
    perform public.publish_verified_grades(target_class,lecturer,result);
  else
    raise exception 'invalid_grade_operation' using errcode='22023';
  end if;
end
$$;

revoke all on function public.set_grade_scale(uuid,numeric,numeric), public.class_seat_usage(uuid), public.change_my_study_plan(uuid,text),
  public.change_class_grades(uuid,text,jsonb,uuid,uuid,numeric) from public, anon, authenticated;
grant execute on function public.set_grade_scale(uuid,numeric,numeric), public.class_seat_usage(uuid), public.change_my_study_plan(uuid,text),
  public.change_class_grades(uuid,text,jsonb,uuid,uuid,numeric) to authenticated;

commit;
