begin;

create function campus_private.emit_notice(
  recipient uuid, notice_category text, event_name text, entity uuid, body jsonb, dedupe text
) returns void language sql set search_path = '' as $$
  insert into public.notifications(recipient_id,category,event_key,entity_id,payload,dedupe_key)
  values(recipient,notice_category,event_name,entity,body,dedupe)
  on conflict (recipient_id,dedupe_key) do nothing
$$;
revoke all on function campus_private.emit_notice(uuid,text,text,uuid,jsonb,text) from public, anon, authenticated, service_role;

create function campus_private.decide_plan(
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
      join public.class_schedules a on a.class_id=i.class_id
      join public.class_schedules b on b.class_id=j.class_id and a.weekday=b.weekday
      where i.plan_id=plan.id and a.starts_at<b.ends_at and b.starts_at<a.ends_at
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
revoke all on function campus_private.decide_plan(uuid,public.plan_status,text) from public, anon, authenticated;
grant execute on function campus_private.decide_plan(uuid,public.plan_status,text) to authenticated;

create function public.decide_study_plan(target_plan uuid, decision public.plan_status, note text default '')
returns void language sql security invoker set search_path = '' as $$
  select campus_private.decide_plan(target_plan,decision,note)
$$;
revoke all on function public.decide_study_plan(uuid,public.plan_status,text) from public, anon, authenticated;
grant execute on function public.decide_study_plan(uuid,public.plan_status,text) to authenticated;

create function campus_private.mark_notices(target_notice uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare changed integer;
begin
  if campus_private.actor() is null then
    raise exception 'active_profile_required' using errcode='42501';
  end if;
  update public.notifications
  set read_at=now()
  where recipient_id=campus_private.actor() and read_at is null and (target_notice is null or id=target_notice);
  get diagnostics changed = row_count;
  return changed;
end
$$;
revoke all on function campus_private.mark_notices(uuid) from public, anon, authenticated;
grant execute on function campus_private.mark_notices(uuid) to authenticated;
create function public.mark_notifications_read(target_notice uuid default null) returns integer
language sql security invoker set search_path = '' as $$
  select campus_private.mark_notices(target_notice)
$$;
revoke all on function public.mark_notifications_read(uuid) from public, anon, authenticated;
grant execute on function public.mark_notifications_read(uuid) to authenticated;

-- Writes lock the parent class so publication and component/grade edits serialize.
create function campus_private.guard_grade_edit() returns trigger
language plpgsql set search_path = '' as $$
declare target uuid;
begin
  if TG_OP='UPDATE' and old.class_id<>new.class_id then
    raise exception 'grade_class_immutable' using errcode='23514';
  end if;
  target := case when TG_OP='DELETE' then old.class_id else new.class_id end;
  perform 1 from public.course_classes where id=target for update;
  if exists(select 1 from public.grade_publications p where p.class_id=target) then
    raise exception 'grades_published' using errcode='23514';
  end if;
  if TG_OP='DELETE' then return old; end if;
  return new;
end
$$;
revoke all on function campus_private.guard_grade_edit() from public, anon, authenticated;
create trigger grades_locked before insert or update or delete on public.grades
for each row execute function campus_private.guard_grade_edit();
create trigger components_locked before insert or update or delete on public.grade_components
for each row execute function campus_private.guard_grade_edit();

create function campus_private.check_publication() returns trigger
language plpgsql set search_path = '' as $$
begin
  perform 1 from public.course_classes where id=new.class_id for update;
  if not exists(select 1 from public.class_lecturers a
                where a.class_id=new.class_id and a.lecturer_id=new.lecturer_id) then
    raise exception 'lecturer_not_assigned' using errcode='23514';
  end if;
  if (select coalesce(sum(weight),0) from public.grade_components where class_id=new.class_id)<>100
     or not exists(select 1 from public.class_enrollments where class_id=new.class_id)
     or exists (
       select 1 from public.class_enrollments e join public.grade_components c on c.class_id=e.class_id
       where e.class_id=new.class_id and not exists (
         select 1 from public.grades g where g.enrollment_id=e.id and g.component_id=c.id
       )
     ) then raise exception 'incomplete_grades_or_weights' using errcode='23514'; end if;
  return new;
end
$$;
revoke all on function campus_private.check_publication() from public, anon, authenticated;
create trigger publication_validation before insert on public.grade_publications
for each row execute function campus_private.check_publication();

revoke update,delete on public.grade_publications,public.final_grades,public.audit_logs,public.study_plan_approvals from service_role;
commit;
