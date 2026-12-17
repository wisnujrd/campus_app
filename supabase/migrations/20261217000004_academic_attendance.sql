begin;


create function campus_private.has_official_lecturer(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.class_lecturers where class_id=target);
$$;

create function campus_private.class_slots(target uuid)
returns table(day date, starts time, ends time)
language sql stable set search_path='' as $$
  select meeting_date,starts_at,ends_at from public.class_meetings where class_id=target and meeting_date is not null
  union all
  select s.starts_on+n, w.starts_at,w.ends_at from public.course_classes c
  join public.semesters s on s.id=c.semester_id join public.class_schedules w on w.class_id=c.id
  cross join lateral generate_series(0,s.ends_on-s.starts_on) n
  where c.id=target and extract(isodow from s.starts_on+n)=w.weekday
    and not exists(select 1 from public.class_meetings m where m.class_id=target and m.meeting_date is not null)
$$;

create function campus_private.classes_overlap(first uuid, second uuid) returns boolean
language sql stable set search_path='' as $$
  select exists(select 1 from campus_private.class_slots(first) a
    join campus_private.class_slots(second) b on a.day=b.day and a.starts<b.ends and b.starts<a.ends)
$$;
revoke all on function campus_private.has_official_lecturer(uuid),campus_private.class_slots(uuid),
  campus_private.classes_overlap(uuid,uuid) from public,anon,authenticated,service_role;

alter table public.learning_materials alter column meeting_id drop not null;
alter table public.learning_materials add constraint material_class_scope foreign key(class_id) references public.course_classes(id);


-- An active student needs to read the active term's catalog before a draft
-- exists. Roster and individual enrollment remain governed by their own RLS.
create or replace function campus_private.offering_visible(target_class uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select campus_private.teaches(target_class) or campus_private.enrolled(target_class) or (
    (select campus_private.actor_role())='student' and exists (
      select 1 from public.course_classes c join public.semesters s on s.id=c.semester_id
      where c.id=target_class and campus_private.has_official_lecturer(c.id) and (s.active or exists (
        select 1 from public.study_plans p
        where p.semester_id=c.semester_id and p.student_id=(select campus_private.actor())
          and p.status in ('draft','revision_required','submitted')
      ))
    )
  )
$$;

create or replace function public.change_my_study_plan(target_class uuid, operation text) returns uuid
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
    if not campus_private.has_official_lecturer(target_class) then
      raise exception 'class_assignment_required' using errcode='23514';
    end if;
    insert into public.study_plan_items(plan_id,student_id,semester_id,class_id)
    values(plan.id,student,term,target_class) on conflict (plan_id,class_id) do nothing;
  elsif not exists (select 1 from public.study_plan_items where plan_id=plan.id) then
    raise exception 'empty_plan' using errcode='23514';
  end if;

  if exists(select 1 from public.study_plan_items i where i.plan_id=plan.id
      and not campus_private.has_official_lecturer(i.class_id)) then
    raise exception 'class_assignment_required' using errcode='23514';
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
    where i.plan_id=plan.id and campus_private.classes_overlap(i.class_id,j.class_id)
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

create or replace function campus_private.decide_plan(
  target_plan uuid, decision public.plan_status, note text
) returns void language plpgsql security definer set search_path = '' as $$
declare
  reviewer uuid := campus_private.actor();
  plan public.study_plans%rowtype;
  history_id uuid;
begin
  if not campus_private.is_admin() then
    raise exception 'admin_required' using errcode='42501';
  end if;
  if decision is null or decision not in ('approved','rejected','revision_required')
     or (decision <> 'approved' and coalesce(btrim(note),'')='') then
    raise exception 'invalid_plan_decision' using errcode='22023';
  end if;

  -- Serialize approvals with catalog, plan-item, and enrollment changes.
  -- Use the same lock order in service code that combines those writes.
  lock table public.course_classes, public.class_schedules, public.course_prerequisites,
    public.courses, public.final_grades, public.study_plan_items,
    public.class_enrollments in share row exclusive mode;
  select * into plan from public.study_plans p where p.id=target_plan for update;
  if not found or plan.status <> 'submitted' then
    raise exception 'plan_not_submitted' using errcode='23514';
  end if;
  if decision = 'approved' then
    if exists(select 1 from public.study_plan_items i where i.plan_id=plan.id
        and not campus_private.has_official_lecturer(i.class_id)) then
      raise exception 'class_assignment_required' using errcode='23514';
    end if;
    if not exists(select 1 from public.study_plan_items i where i.plan_id=plan.id) then
      raise exception 'empty_plan' using errcode='23514';
    end if;
    if (
      select sum(c.credits)
      from public.study_plan_items i join public.course_classes cc on cc.id=i.class_id
      join public.courses c on c.id=cc.course_id where i.plan_id=plan.id
    ) > plan.max_credits then raise exception 'credit_limit' using errcode='23514'; end if;
    if exists(
      select 1 from public.study_plan_items i join public.course_classes cc on cc.id=i.class_id
      where i.plan_id=plan.id group by cc.course_id having count(*)>1
    ) then raise exception 'duplicate_course' using errcode='23514'; end if;
    if exists(
      select 1 from public.study_plan_items i join public.course_classes cc on cc.id=i.class_id
      join public.course_prerequisites r on r.course_id=cc.course_id
      where i.plan_id=plan.id and not exists (
        select 1 from public.class_enrollments e join public.course_classes prior on prior.id=e.class_id
        join public.final_grades f on f.enrollment_id=e.id
        where e.student_id=plan.student_id and prior.course_id=r.prerequisite_id and f.passed
      )
    ) then raise exception 'prerequisite_missing' using errcode='23514'; end if;
    if exists(
      select 1 from public.study_plan_items i join public.course_classes cc on cc.id=i.class_id
      where i.plan_id=plan.id and (
        cc.reserved_seats + (select count(*) from public.class_enrollments e where e.class_id=cc.id)
      ) >= cc.capacity
    ) then raise exception 'class_full' using errcode='23514'; end if;
    if exists(
      select 1 from public.study_plan_items i left join public.class_schedules s on s.class_id=i.class_id
      where i.plan_id=plan.id and s.id is null
    ) then raise exception 'schedule_missing' using errcode='23514'; end if;
    if exists(
      select 1 from public.study_plan_items i join public.study_plan_items j on i.plan_id=j.plan_id and i.id<j.id
    where i.plan_id=plan.id and campus_private.classes_overlap(i.class_id,j.class_id)
    ) then raise exception 'schedule_conflict' using errcode='23514'; end if;

    insert into public.class_enrollments(plan_item_id,student_id,class_id)
    select i.id,i.student_id,i.class_id from public.study_plan_items i where i.plan_id=plan.id;
  end if;

  update public.study_plans set status=decision,updated_at=now() where id=plan.id;
  insert into public.study_plan_approvals(plan_id,actor_id,decision,note)
  values(plan.id,reviewer,decision,coalesce(btrim(note),'')) returning id into history_id;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(reviewer,'study_plan.decision',plan.id,jsonb_build_object('status',decision,'history_id',history_id));
  perform campus_private.emit_notice(plan.student_id,'academic','planDecision',plan.id,
    jsonb_build_object('status',decision),'plan-decision:'||history_id);
end
$$;

create or replace function public.open_attendance(target_class uuid, meeting_number integer, duration_minutes integer,
  center_lat double precision, center_lon double precision, radius integer, max_accuracy integer default 50)
returns uuid language plpgsql security definer set search_path = '' as $$
declare meeting uuid; scheduled_on date; result uuid; observed timestamptz; recipient uuid;
begin
  if not coalesce(campus_private.teaches(target_class),false) then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  if (meeting_number between 1 and 52 and duration_minutes between 1 and 180
      and center_lat between -90 and 90 and center_lon between -180 and 180
      and radius between 1 and 10000 and max_accuracy between 1 and 100) is not true then
    raise exception 'attendance_settings' using errcode='22023';
  end if;
  perform 1 from public.course_classes where id=target_class for update;
  if not coalesce(campus_private.teaches(target_class),false) then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  observed := clock_timestamp();
  if exists(select 1 from public.attendance_sessions where class_id=target_class
      and closed_at is null and ends_at>observed) then
    raise exception 'attendance_already_open' using errcode='23514';
  end if;
  select id,meeting_date into meeting,scheduled_on from public.class_meetings
    where class_id=target_class and number=meeting_number;
  if meeting is null or scheduled_on is null then raise exception 'attendance_unplanned' using errcode='23514'; end if;
  if scheduled_on>(observed at time zone 'Asia/Jakarta')::date then
    raise exception 'attendance_future_meeting' using errcode='23514';
  end if;
  insert into public.attendance_sessions(meeting_id,class_id,opened_by,starts_at,ends_at,latitude,longitude,radius_m,max_accuracy_m)
    values(meeting,target_class,campus_private.actor(),observed,observed+make_interval(mins=>duration_minutes),
      center_lat,center_lon,radius,max_accuracy) returning id into result;
  for recipient in select e.student_id from public.class_enrollments e
    join public.profiles p on p.id=e.student_id and p.active where e.class_id=target_class
  loop
    perform campus_private.emit_notice(recipient,'attendance','attendanceOpened',result,
      jsonb_build_object('meeting_id',meeting),'attendance-open:'||result);
  end loop;
  return result;
end
$$;

create or replace function public.attendance_overview()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('server_now',statement_timestamp(),'classes',coalesce(jsonb_agg(
    jsonb_build_object('id',c.id,'title',course.name,
      'size',(select count(*) from public.class_enrollments e where e.class_id=c.id),
      'reports',coalesce((select jsonb_agg(jsonb_build_object(
        'number',m.number,'meeting_id',m.id,'meeting_date',m.meeting_date,'topic',m.topic,
        'description',m.description,'session',to_jsonb(s),
        'present',coalesce((select jsonb_agg(jsonb_build_object(
          'session_id',r.session_id,'enrollment_id',r.enrollment_id,'checked_at',r.checked_at,
          'name',p.full_name,'nim',st.nim) order by r.checked_at)
          from public.attendance_records r
          join public.class_enrollments e on e.id=r.enrollment_id
          join public.students st on st.id=e.student_id
          join public.profiles p on p.id=e.student_id
          where r.meeting_id=m.id and
            (campus_private.teaches(c.id) or e.student_id=campus_private.actor())), '[]'::jsonb))
        order by s.starts_at desc)
        from public.class_meetings m
        cross join lateral (select x.* from public.attendance_sessions x where x.meeting_id=m.id
          order by x.starts_at desc, x.id desc limit 1) s
        where m.class_id=c.id),'[]'::jsonb))
    order by course.name,c.section),'[]'::jsonb))
  from public.course_classes c join public.courses course on course.id=c.course_id
  where campus_private.teaches(c.id) or campus_private.enrolled(c.id)
$$;

commit;
