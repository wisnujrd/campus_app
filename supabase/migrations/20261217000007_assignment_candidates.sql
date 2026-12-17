begin;
create function public.lecturer_assignment_candidates(target uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare teacher record; conflict boolean; result jsonb := '[]'::jsonb;
begin
  if not campus_private.is_admin() then
    raise exception 'admin_required' using errcode='42501';
  end if;
  for teacher in
    select l.id,l.nidn,p.full_name,p.active from public.lecturers l
    join public.profiles p on p.id=l.id order by p.full_name
  loop
    conflict := false;
    begin
      perform campus_private.check_lecturer_assignment(target,teacher.id);
    exception when check_violation then
      if sqlerrm <> 'lecturer_schedule_conflict' then raise; end if;
      conflict := true;
    end;
    result := result || jsonb_build_array(to_jsonb(teacher) || jsonb_build_object(
      'conflict',conflict,'teaching',coalesce((
        select jsonb_agg(jsonb_build_object('course',co.name,'section',c.section,
          'weekday',w.weekday,'start',w.starts_at,'end',w.ends_at) order by w.weekday,w.starts_at)
        from public.class_lecturers a join public.course_classes c on c.id=a.class_id
        join public.courses co on co.id=c.course_id join public.class_schedules w on w.class_id=c.id
        where a.lecturer_id=teacher.id and c.semester_id=(select semester_id from public.course_classes where id=target)
      ),'[]'::jsonb)));
  end loop;
  return result;
end
$$;
revoke all on function public.lecturer_assignment_candidates(uuid) from public,anon,authenticated,service_role;
grant execute on function public.lecturer_assignment_candidates(uuid) to authenticated;
commit;
