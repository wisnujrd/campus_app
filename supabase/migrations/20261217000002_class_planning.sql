begin;
alter table public.class_meetings
  add column meeting_date date,
  add column starts_at time,
  add column ends_at time,
  add column room_id uuid references public.rooms(id),
  add column topic text not null default '' check (length(topic)<=150),
  add column description text not null default '' check (length(description)<=2000),
  add constraint class_meetings_schedule_complete check (
    (meeting_date is null and starts_at is null and ends_at is null and room_id is null)
    or (meeting_date is not null and starts_at is not null and ends_at is not null and ends_at>starts_at and room_id is not null));
alter table public.class_meetings drop constraint class_meetings_number_check;
alter table public.class_meetings add constraint class_meetings_number_check check (number between 1 and 52);
create index class_meetings_date_time on public.class_meetings(meeting_date,starts_at) where meeting_date is not null;

create function campus_private.lock_class_planning() returns void
language sql set search_path='' as $$
  lock table public.course_classes, public.class_schedules, public.course_prerequisites,
    public.courses, public.final_grades, public.study_plan_items, public.class_enrollments,
    public.class_lecturers, public.semesters, public.class_meetings in share row exclusive mode;
$$;

create function campus_private.validate_class_planning(target uuid) returns void
language plpgsql set search_path='' as $$
begin
  if exists (
    select 1 from public.class_meetings m join public.course_classes c on c.id=m.class_id
    join public.semesters s on s.id=c.semester_id where m.class_id=target
      and m.meeting_date not between s.starts_on and s.ends_on
  ) then raise exception 'meeting_outside_semester' using errcode='23514'; end if;
  if exists (
    select 1 from public.class_meetings a join public.class_meetings b
      on a.id<>b.id and a.meeting_date=b.meeting_date
      and a.starts_at<b.ends_at and b.starts_at<a.ends_at
    where a.class_id=target and (a.class_id=b.class_id or a.room_id=b.room_id or exists (
      select 1 from public.class_lecturers x join public.class_lecturers y using(lecturer_id)
      where x.class_id=a.class_id and y.class_id=b.class_id
    ) or exists (
      select 1 from public.class_enrollments x join public.class_enrollments y using(student_id)
      where x.class_id=a.class_id and y.class_id=b.class_id
    ))
  ) then raise exception 'schedule_conflict' using errcode='23514'; end if;
  if exists (
    select 1 from public.class_meetings a join public.class_schedules b on a.class_id<>b.class_id
      and extract(isodow from a.meeting_date)=b.weekday
      and a.starts_at<b.ends_at and b.starts_at<a.ends_at
    join public.course_classes c on c.id=b.class_id join public.semesters s on s.id=c.semester_id
    where a.class_id=target and a.meeting_date between s.starts_on and s.ends_on
      and not exists(select 1 from public.class_meetings m where m.class_id=b.class_id and m.meeting_date is not null)
      and (a.room_id=b.room_id or exists (
        select 1 from public.class_lecturers x join public.class_lecturers y using(lecturer_id)
        where x.class_id=a.class_id and y.class_id=b.class_id
      ) or exists (
        select 1 from public.class_enrollments x join public.class_enrollments y using(student_id)
        where x.class_id=a.class_id and y.class_id=b.class_id
      ))
  ) then raise exception 'schedule_conflict' using errcode='23514'; end if;
end
$$;

create function public.create_planned_class(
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
    select result, n, first_meeting+((n-1)*7)::integer, begins, finishes, room,
        coalesce(btrim(agenda->>'topic'),''), coalesce(btrim(agenda->>'description'),'')
    from jsonb_array_elements(agendas) with ordinality as a(agenda,n);
  perform campus_private.validate_class_planning(result);
  return result;
end
$$;

create function public.update_class_meeting(target uuid, scheduled_on date, title text, summary text)
returns void language plpgsql security definer set search_path='' as $$
declare m public.class_meetings%rowtype; weekly public.class_schedules%rowtype;
begin
  if not campus_private.is_admin() then raise exception 'admin_required' using errcode='42501'; end if;
  perform campus_private.lock_class_planning();
  select * into strict m from public.class_meetings where id=target for update;
  perform 1 from public.course_classes where id=m.class_id for update;
  if scheduled_on is distinct from m.meeting_date then
    if scheduled_on is null or exists(select 1 from public.attendance_sessions where meeting_id=target) then
      raise exception 'meeting_history_locked' using errcode='23514';
    end if;
    if m.meeting_date is null then
      select * into strict weekly from public.class_schedules where class_id=m.class_id;
      m.starts_at := weekly.starts_at;
      m.ends_at := weekly.ends_at;
      m.room_id := weekly.room_id;
    end if;
  end if;
  update public.class_meetings set meeting_date=scheduled_on, starts_at=m.starts_at, ends_at=m.ends_at,
    room_id=m.room_id, topic=coalesce(btrim(title),''), description=coalesce(btrim(summary),'') where id=target;
  perform campus_private.validate_class_planning(m.class_id);
end
$$;

revoke all on function campus_private.lock_class_planning(),campus_private.validate_class_planning(uuid)
  from public,anon,authenticated,service_role;
revoke all on function public.create_planned_class(jsonb,uuid,date,integer,time,time,jsonb),
  public.update_class_meeting(uuid,date,text,text) from public,anon,authenticated,service_role;
grant execute on function public.create_planned_class(jsonb,uuid,date,integer,time,time,jsonb),
  public.update_class_meeting(uuid,date,text,text) to authenticated;
commit;
