begin;

create or replace function public.create_planned_class(
  details jsonb, room uuid, first_on date, day_of_week integer, begins time, finishes time, agendas jsonb
) returns uuid language plpgsql security definer set search_path='' as $$
declare result uuid; first_meeting date;
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  if (room is not null and first_on is not null and day_of_week between 1 and 7
    and begins<finishes and jsonb_typeof(agendas)='array') is not true
  then raise exception 'invalid_meeting_plan' using errcode='22023'; end if;
  if jsonb_array_length(agendas) not between 1 and 52 then
    raise exception 'invalid_meeting_plan' using errcode='22023';
  end if;
  perform campus_private.lock_class_planning();
  result := public.write_academic_master('course_classes','create',null,details);
  first_meeting := first_on + ((day_of_week-extract(isodow from first_on)::integer+7)%7);
  insert into public.class_schedules(class_id,room_id,weekday,starts_at,ends_at)
    values(result,room,day_of_week,begins,finishes);
  insert into public.class_meetings(class_id,number,meeting_date,starts_at,ends_at,room_id,topic,description)
    select result, n, coalesce(nullif(agenda->>'meeting_date','')::date, first_meeting+((n-1)*7)::integer), begins, finishes, room,
        coalesce(btrim(agenda->>'topic'),''), coalesce(btrim(agenda->>'description'),'')
    from jsonb_array_elements(agendas) with ordinality as a(agenda,n);
  perform campus_private.validate_class_planning(result);
  return result;
end
$$;

commit;
