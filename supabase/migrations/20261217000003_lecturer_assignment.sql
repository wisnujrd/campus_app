begin;
create table public.lecturer_assignments (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.course_classes(id),
  lecturer_id uuid not null references public.lecturers(id),
  submitted_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  status text not null check (status in ('pending','accepted','rejection_requested','rejection_approved','reconsider')),
  legacy boolean not null default false
);
create unique index lecturer_assignment_in_flight on public.lecturer_assignments(class_id)
  where not legacy and status<>'rejection_approved';
create index lecturer_assignments_recipient on public.lecturer_assignments(lecturer_id);
create table public.lecturer_assignment_events (
  id bigint generated always as identity primary key,
  assignment_id uuid not null references public.lecturer_assignments(id),
  actor_id uuid references public.profiles(id),
  status text not null,
  note text not null default '',
  created_at timestamptz not null default clock_timestamp()
);
alter table public.lecturer_assignments enable row level security;
alter table public.lecturer_assignment_events enable row level security;
revoke all on public.lecturer_assignments,public.lecturer_assignment_events
  from public,anon,authenticated,service_role;
grant select on public.lecturer_assignments,public.lecturer_assignment_events to authenticated;
create policy lecturer_assignments_read on public.lecturer_assignments for select to authenticated
using (campus_private.is_admin() or lecturer_id=campus_private.actor());
create policy lecturer_assignment_events_read on public.lecturer_assignment_events for select to authenticated
using (exists(select 1 from public.lecturer_assignments a where a.id=assignment_id));

-- Preserve established teaching links, including synthetic seed loaded after migrations.
create function campus_private.snapshot_teaching_link() returns trigger
language plpgsql security definer set search_path='' as $$
declare assignment uuid;
begin
  if not exists(select 1 from public.lecturer_assignments
      where class_id=new.class_id and lecturer_id=new.lecturer_id and status='accepted') then
    insert into public.lecturer_assignments(class_id,lecturer_id,status,legacy)
      values(new.class_id,new.lecturer_id,'accepted',true) returning id into assignment;
    insert into public.lecturer_assignment_events(assignment_id,status)
      values(assignment,'accepted');
  end if;
  return new;
end
$$;
with imported as (
  insert into public.lecturer_assignments(class_id,lecturer_id,status,legacy)
  select class_id,lecturer_id,'accepted',true from public.class_lecturers returning id
)
insert into public.lecturer_assignment_events(assignment_id,status)
select id,'accepted' from imported;
create trigger snapshot_teaching_link after insert on public.class_lecturers for each row
execute function campus_private.snapshot_teaching_link();

create function campus_private.check_lecturer_assignment(target uuid, teacher uuid) returns void
language plpgsql set search_path='' as $$
begin
  if exists (
    with reserved as (
      select class_id from public.lecturer_assignments where lecturer_id=teacher and status<>'rejection_approved'
      union select class_id from public.class_lecturers where lecturer_id=teacher
    )
    select 1 from public.class_meetings a join reserved r on r.class_id<>target
    join public.course_classes c on c.id=r.class_id join public.semesters s on s.id=c.semester_id
    where a.class_id=target and a.meeting_date is not null and (
      exists(select 1 from public.class_meetings b where b.class_id=r.class_id
        and a.meeting_date=b.meeting_date and a.starts_at<b.ends_at and b.starts_at<a.ends_at)
      or (not exists(select 1 from public.class_meetings b where b.class_id=r.class_id and b.meeting_date is not null)
        and a.meeting_date between s.starts_on and s.ends_on
        and exists(select 1 from public.class_schedules b where b.class_id=r.class_id
          and extract(isodow from a.meeting_date)=b.weekday and a.starts_at<b.ends_at and b.starts_at<a.ends_at))
    )
  ) then raise exception 'lecturer_schedule_conflict' using errcode='23514'; end if;
end
$$;

create function campus_private.check_meeting_reservations() returns trigger
language plpgsql set search_path='' as $$
declare teacher uuid;
begin
  if new.meeting_date is not null then
    for teacher in select lecturer_id from public.lecturer_assignments
      where class_id=new.class_id and status<>'rejection_approved'
    loop
      perform campus_private.check_lecturer_assignment(new.class_id,teacher);
    end loop;
  end if;
  return new;
end
$$;
create trigger check_meeting_reservations after insert or update of meeting_date,starts_at,ends_at,room_id
on public.class_meetings for each row execute function campus_private.check_meeting_reservations();

alter function public.write_academic_relation(text,boolean,uuid,uuid) set schema campus_private;
revoke all on function campus_private.write_academic_relation(text,boolean,uuid,uuid)
  from public,anon,authenticated,service_role;
create function public.write_academic_relation(entity text, link boolean, parent uuid, child uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
  if entity='class_lecturers' then
    raise exception 'assignment_workflow_required' using errcode='42501';
  end if;
  perform campus_private.write_academic_relation(entity,link,parent,child);
end
$$;

create function public.change_lecturer_assignment(
  command text, target uuid, teacher uuid default null, reason text default ''
) returns uuid language plpgsql security definer set search_path='' as $$
declare a public.lecturer_assignments%rowtype; next_status text; actor uuid; recipient uuid; event_id bigint;
begin
  actor := campus_private.actor();
  if actor is null then raise exception 'assignment_forbidden' using errcode='42501'; end if;
  reason := coalesce(btrim(reason),'');
  perform campus_private.lock_class_planning();
  lock table public.lecturer_assignments in share row exclusive mode;
  if command='propose' then
    if not campus_private.is_admin() then raise exception 'assignment_forbidden' using errcode='42501'; end if;
    if not exists(select 1 from public.class_meetings where class_id=target and meeting_date is not null)
      or not exists(select 1 from public.lecturers l join public.profiles p on p.id=l.id where l.id=teacher and p.active)
      or exists(select 1 from public.class_lecturers where class_id=target)
      or exists(select 1 from public.lecturer_assignments where class_id=target and status<>'rejection_approved')
    then raise exception 'assignment_unavailable' using errcode='23514'; end if;
    perform campus_private.check_lecturer_assignment(target,teacher);
    insert into public.lecturer_assignments(class_id,lecturer_id,submitted_by,status)
      values(target,teacher,actor,'pending') returning * into a;
    next_status := 'pending';
  else
    select * into a from public.lecturer_assignments where id=target for update;
    if not found or (not campus_private.is_admin() and actor<>a.lecturer_id) then
      raise exception 'assignment_forbidden' using errcode='42501';
    end if;
    if a.legacy then raise exception 'assignment_unavailable' using errcode='23514'; end if;
    if command in ('accept','reject') and actor=a.lecturer_id and a.status in ('pending','reconsider') then
      if command='reject' and reason='' then raise exception 'assignment_reason_required' using errcode='22023'; end if;
      next_status := case when command='accept' then 'accepted' else 'rejection_requested' end;
      if next_status='accepted' then
        perform campus_private.check_lecturer_assignment(a.class_id,a.lecturer_id);
      end if;
    elsif command in ('approve_rejection','return_rejection') and campus_private.is_admin()
      and a.status='rejection_requested' then
      next_status := case when command='approve_rejection' then 'rejection_approved' else 'reconsider' end;
    else raise exception 'assignment_transition_invalid' using errcode='23514';
    end if;
    update public.lecturer_assignments set status=next_status where id=a.id;
    if next_status='accepted' then
      insert into public.class_lecturers(class_id,lecturer_id) values(a.class_id,a.lecturer_id);
    end if;
  end if;
  insert into public.lecturer_assignment_events(assignment_id,actor_id,status,note)
    values(a.id,actor,next_status,reason) returning id into event_id;
  recipient := case when actor=a.lecturer_id then a.submitted_by else a.lecturer_id end;
  if recipient is not null and exists(select 1 from public.profiles where id=recipient and active) then
    perform campus_private.emit_notice(recipient,'academic','lecturerAssignment',a.id,
      jsonb_build_object('status',next_status),'lecturer-assignment:'||event_id);
  end if;
  return a.id;
end
$$;

create function public.lecturer_assignment_overview() returns jsonb
language sql stable security definer set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'class_id',a.class_id,'status',a.status,
    'lecturer',p.full_name,'section',c.section,'course',co.name,'semester',s.code,'capacity',c.capacity,
    'meetings',coalesce((select jsonb_agg(to_jsonb(m)||jsonb_build_object('room',r.name) order by m.number)
      from public.class_meetings m left join public.rooms r on r.id=m.room_id where m.class_id=c.id),'[]'::jsonb),
    'events',coalesce((select jsonb_agg(to_jsonb(e) order by e.id)
      from public.lecturer_assignment_events e where e.assignment_id=a.id),'[]'::jsonb))
    order by a.created_at desc),'[]'::jsonb)
  from public.lecturer_assignments a join public.course_classes c on c.id=a.class_id
  join public.profiles p on p.id=a.lecturer_id join public.courses co on co.id=c.course_id
  join public.semesters s on s.id=c.semester_id
  where campus_private.is_admin() or a.lecturer_id=campus_private.actor()
$$;

revoke all on function campus_private.snapshot_teaching_link(),campus_private.check_meeting_reservations(),
  campus_private.check_lecturer_assignment(uuid,uuid) from public,anon,authenticated,service_role;
revoke all on function public.write_academic_relation(text,boolean,uuid,uuid),
  public.change_lecturer_assignment(text,uuid,uuid,text),public.lecturer_assignment_overview()
  from public,anon,authenticated,service_role;
grant execute on function public.write_academic_relation(text,boolean,uuid,uuid),
  public.change_lecturer_assignment(text,uuid,uuid,text),public.lecturer_assignment_overview() to authenticated;
commit;
