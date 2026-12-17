begin;
alter function public.write_academic_master(text,text,uuid,jsonb) set schema campus_private;
revoke all on function campus_private.write_academic_master(text,text,uuid,jsonb)
  from public,anon,authenticated,service_role;
create function public.write_academic_master(entity text, operation text, target uuid, fields jsonb)
returns uuid language plpgsql security definer set search_path='' as $$
declare result uuid; planned uuid;
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  if entity in ('class_schedules','course_classes','semesters') then
    perform campus_private.lock_class_planning();
  end if;
  if entity='class_schedules' and exists(
    select 1 from public.class_meetings m where m.meeting_date is not null and
      (m.class_id=(fields->>'class_id')::uuid or m.class_id=(select class_id from public.class_schedules where id=target))
  ) then raise exception 'meeting_workflow_required' using errcode='23514'; end if;
  if entity='course_classes' and operation='edit' and (fields ? 'semester_id' or fields ? 'course_id')
      and exists(select 1 from public.class_meetings m where m.class_id=target)
      and exists(select 1 from public.course_classes c where c.id=target and
        ((fields ? 'semester_id' and c.semester_id is distinct from (fields->>'semester_id')::uuid)
        or (fields ? 'course_id' and c.course_id is distinct from (fields->>'course_id')::uuid)))
  then raise exception 'meeting_history_locked' using errcode='23514'; end if;
  result := campus_private.write_academic_master(entity,operation,target,fields);
  if entity in ('class_schedules','semesters') then
    for planned in select distinct class_id from public.class_meetings where meeting_date is not null loop
      perform campus_private.validate_class_planning(planned);
    end loop;
  end if;
  return result;
end
$$;
revoke all on function public.write_academic_master(text,text,uuid,jsonb) from public,anon,authenticated,service_role;
grant execute on function public.write_academic_master(text,text,uuid,jsonb) to authenticated;
commit;
