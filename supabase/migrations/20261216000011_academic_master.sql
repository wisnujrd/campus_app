begin;

create function public.write_academic_master(entity text, operation text, target uuid, fields jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  allowed text[];
  columns text;
  values_sql text;
  assignments text;
  result uuid;
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  allowed := case entity
    when 'faculties' then array['code','name']
    when 'study_programs' then array['faculty_id','code','name']
    when 'academic_years' then array['label','starts_on','ends_on']
    when 'semesters' then array['academic_year_id','code','starts_on','ends_on','active']
    when 'rooms' then array['code','name']
    when 'courses' then array['code','name','credits']
    when 'curricula' then array['program_id','name']
    when 'course_classes' then array['course_id','semester_id','section','capacity','required']
    when 'class_schedules' then array['class_id','room_id','weekday','starts_at','ends_at']
    else null end;
  if allowed is null or operation is null or operation not in ('create','edit','delete')
    or ((operation='create') <> (target is null))
    or fields is null or jsonb_typeof(fields)<>'object'
    or exists(select 1 from jsonb_object_keys(fields) k where not k=any(allowed)) then
    raise exception 'invalid_master_command' using errcode='22023';
  end if;
  if exists (select 1 from jsonb_each_text(fields) j
    where j.key in ('code','name','label','section') and (btrim(j.value)='' or length(j.value)>150)) then
    raise exception 'invalid_master_label' using errcode='23514';
  end if;
  lock table public.course_classes, public.class_schedules, public.course_prerequisites,
    public.courses, public.final_grades, public.study_plan_items,
    public.class_enrollments, public.class_lecturers, public.semesters in share row exclusive mode;
  if entity='course_classes' and operation='edit' and exists (
    select 1 from public.course_classes c where c.id=target
      and ((fields ? 'course_id' and c.course_id is distinct from (fields->>'course_id')::uuid)
        or (fields ? 'semester_id' and c.semester_id is distinct from (fields->>'semester_id')::uuid))
      and exists(select 1 from public.study_plan_items i where i.class_id=c.id)
  ) then raise exception 'class_history_locked' using errcode='23514'; end if;
  if entity='courses' and operation='edit' and fields ? 'credits' and exists (
    select 1 from public.courses c join public.course_classes cc on cc.course_id=c.id
      join public.class_enrollments e on e.class_id=cc.id
    where c.id=target and c.credits is distinct from (fields->>'credits')::integer
  ) then raise exception 'course_credits_locked' using errcode='23514'; end if;
  if operation='delete' then
    execute format('delete from public.%I where id=$1 returning id',entity) into result using target;
  else
    if fields='{}'::jsonb then raise exception 'missing_master_fields' using errcode='22023'; end if;
    select string_agg(format('%I',k),','), string_agg(format('value.%I',k),','),
      string_agg(format('%I=value.%I',k,k),',')
      into columns, values_sql, assignments from jsonb_object_keys(fields) k;
    if entity='semesters' and fields->'active'='true'::jsonb then
      update public.semesters set active=false where active and id is distinct from target;
    end if;
    if operation='create' then
      execute format('insert into public.%1$I(%2$s) select %3$s from jsonb_populate_record(null::public.%1$I,$1) value returning id',
        entity,columns,values_sql) into result using fields;
    else
      execute format('update public.%1$I set %2$s from jsonb_populate_record(null::public.%1$I,$1) value where public.%1$I.id=$2 returning public.%1$I.id',
        entity,assignments) into result using fields,target;
    end if;
  end if;
  if result is null then raise exception 'master_not_found' using errcode='22023'; end if;
  if entity='course_classes' and exists (
    select 1 from public.course_classes c where c.id=result and
      c.reserved_seats+(select count(*) from public.class_enrollments e where e.class_id=c.id)>c.capacity
  ) then raise exception 'class_over_capacity' using errcode='23514'; end if;
  if entity in ('class_schedules','course_classes') then perform campus_private.check_schedule_conflicts(); end if;
  if entity='course_classes' and operation='create' then
    insert into public.grade_components(class_id,name,weight)
    values(result,'Tugas',30),(result,'UTS',30),(result,'UAS',40);
  end if;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(campus_private.actor(),'academic_master.'||operation,result,jsonb_build_object('table',entity));
  return result;
end
$$;

create function campus_private.check_schedule_conflicts() returns void
language plpgsql set search_path = '' as $$
begin
  if exists (
    select 1 from public.class_schedules a join public.class_schedules b on a.id<b.id
      and a.weekday=b.weekday and a.starts_at<b.ends_at and b.starts_at<a.ends_at
    join public.course_classes ca on ca.id=a.class_id
    join public.course_classes cb on cb.id=b.class_id and ca.semester_id=cb.semester_id
    where a.class_id=b.class_id or a.room_id=b.room_id or exists (
      select 1 from public.class_lecturers x join public.class_lecturers y on y.lecturer_id=x.lecturer_id
      where x.class_id=a.class_id and y.class_id=b.class_id
    )
  ) then raise exception 'schedule_conflict' using errcode='23514'; end if;
end
$$;
revoke all on function campus_private.check_schedule_conflicts() from public, anon, authenticated;

create function public.write_academic_relation(entity text, link boolean, parent uuid, child uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  if parent is null or child is null or link is null then
    raise exception 'invalid_master_relation' using errcode='22023';
  end if;
  lock table public.course_classes, public.class_schedules, public.course_prerequisites,
    public.courses, public.final_grades, public.study_plan_items,
    public.class_enrollments, public.class_lecturers, public.semesters in share row exclusive mode;
  case entity
    when 'class_lecturers' then
      if link then
        insert into public.class_lecturers(class_id,lecturer_id) values(parent,child) on conflict do nothing;
        perform campus_private.check_schedule_conflicts();
      else delete from public.class_lecturers where class_id=parent and lecturer_id=child;
      end if;
    when 'curriculum_courses' then
      if link then insert into public.curriculum_courses(curriculum_id,course_id) values(parent,child) on conflict do nothing;
      else delete from public.curriculum_courses where curriculum_id=parent and course_id=child;
      end if;
    when 'course_prerequisites' then
      if link then
        if exists (
          with recursive prerequisites(id) as (
            select child union select p.prerequisite_id from public.course_prerequisites p
            join prerequisites r on r.id=p.course_id
          ) select 1 from prerequisites where id=parent
        ) then raise exception 'prerequisite_cycle' using errcode='23514'; end if;
        insert into public.course_prerequisites(course_id,prerequisite_id) values(parent,child) on conflict do nothing;
      else delete from public.course_prerequisites where course_id=parent and prerequisite_id=child;
      end if;
    else raise exception 'invalid_master_relation' using errcode='22023';
  end case;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(campus_private.actor(),'academic_master.relation',parent,jsonb_build_object('table',entity,'link',link,'child',child));
end
$$;

revoke all on function public.write_academic_master(text,text,uuid,jsonb),
  public.write_academic_relation(text,boolean,uuid,uuid) from public, anon, authenticated;
grant execute on function public.write_academic_master(text,text,uuid,jsonb),
  public.write_academic_relation(text,boolean,uuid,uuid) to authenticated;

commit;
