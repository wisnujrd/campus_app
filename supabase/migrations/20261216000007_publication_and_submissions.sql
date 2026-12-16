begin;

-- The trusted adapter supplies the approved grade-point mapping. PostgreSQL
-- calculates the weighted score, validates the full roster and commits once.
create function public.publish_verified_grades(
  target_class uuid, verified_lecturer uuid, grade_results jsonb
) returns integer language plpgsql security definer set search_path = '' as $$
declare
  roster_size integer;
begin
  -- Keep lock ordering compatible with KRS approval.
  lock table public.course_classes, public.final_grades, public.class_enrollments
    in share row exclusive mode;
  perform 1 from public.course_classes where id=target_class for update;
  if not found then raise exception 'class_not_found' using errcode='22023'; end if;
  if not exists(
    select 1 from public.class_lecturers a join public.profiles p on p.id=a.lecturer_id
    where a.class_id=target_class and a.lecturer_id=verified_lecturer and p.active and p.role='lecturer'
  ) then raise exception 'lecturer_not_assigned' using errcode='42501'; end if;
  if grade_results is null or jsonb_typeof(grade_results)<>'array' then
    raise exception 'invalid_grade_results' using errcode='22023';
  end if;
  select count(*) into roster_size from public.class_enrollments e where e.class_id=target_class;
  if roster_size=0 or jsonb_array_length(grade_results)<>roster_size or (
    select count(distinct r.enrollment_id)
    from jsonb_to_recordset(grade_results) as r(enrollment_id uuid,grade_point numeric,passed boolean)
    join public.class_enrollments e on e.id=r.enrollment_id and e.class_id=target_class
    where r.grade_point between 0 and 4 and r.passed is not null
  )<>roster_size then raise exception 'grade_results_do_not_match_roster' using errcode='23514'; end if;

  insert into public.grade_publications(class_id,lecturer_id) values(target_class,verified_lecturer);
  insert into public.final_grades(enrollment_id,class_id,final_score,grade_point,passed)
  select r.enrollment_id,target_class,sum(g.score*c.weight)/100.0,r.grade_point,r.passed
  from jsonb_to_recordset(grade_results) as r(enrollment_id uuid,grade_point numeric,passed boolean)
  join public.grades g on g.enrollment_id=r.enrollment_id and g.class_id=target_class
  join public.grade_components c on c.id=g.component_id and c.class_id=target_class
  group by r.enrollment_id,r.grade_point,r.passed;

  insert into public.notifications(recipient_id,category,event_key,entity_id,payload,dedupe_key)
  select distinct e.student_id,'academic','gradesPublished',target_class,
    jsonb_build_object('class_id',target_class),'grades-published:'||target_class
  from public.class_enrollments e where e.class_id=target_class
  on conflict (recipient_id,dedupe_key) do nothing;
  insert into public.audit_logs(actor_id,action,entity_id)
  values(verified_lecturer,'grades.publish',target_class);
  return roster_size;
end
$$;
revoke all on function public.publish_verified_grades(uuid,uuid,jsonb) from public, anon, authenticated, service_role;
grant execute on function public.publish_verified_grades(uuid,uuid,jsonb) to service_role;
revoke insert on public.grade_publications,public.final_grades from service_role;

create function campus_private.check_submission() returns trigger
language plpgsql set search_path = '' as $$
declare
  task public.assignments%rowtype;
  revision boolean := true;
begin
  if TG_OP='UPDATE' then
    if (old.assignment_id,old.enrollment_id,old.class_id) <>
       (new.assignment_id,new.enrollment_id,new.class_id) then
      raise exception 'submission_scope_immutable' using errcode='23514';
    end if;
    revision := old.attachment_id<>new.attachment_id or old.submitted_at<>new.submitted_at;
    if revision and old.graded_at is not null then
      raise exception 'submission_graded' using errcode='23514';
    end if;
  end if;
  select a.* into strict task from public.assignments a
    where a.id=new.assignment_id and a.class_id=new.class_id for share;
  if revision then
    if task.published_at is null or task.published_at > clock_timestamp() or task.due_at < clock_timestamp() then
      raise exception 'assignment_closed' using errcode='23514';
    end if;
    if not exists (
      select 1 from public.attachment_objects f
      join public.class_enrollments e on e.student_id=f.owner_id
      where f.id=new.attachment_id and f.bucket='campus-submissions' and e.id=new.enrollment_id and e.class_id=new.class_id
    ) then raise exception 'submission_attachment_owner_mismatch' using errcode='23514'; end if;
    new.submitted_at := clock_timestamp();
  end if;
  if new.score > task.max_score then
    raise exception 'score_above_maximum' using errcode='23514';
  end if;
  return new;
end
$$;
revoke all on function campus_private.check_submission() from public, anon, authenticated;
create trigger submissions_validate before insert or update on public.assignment_submissions
for each row execute function campus_private.check_submission();
commit;
