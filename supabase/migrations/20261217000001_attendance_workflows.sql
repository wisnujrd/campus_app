begin;
create extension if not exists pgcrypto with schema extensions;

create table campus_private.attendance_qr_key (
  singleton boolean primary key default true check (singleton),
  secret bytea not null
);
alter table campus_private.attendance_qr_key enable row level security;
revoke all on campus_private.attendance_qr_key from public, anon, authenticated, service_role;
insert into campus_private.attendance_qr_key(secret) values(extensions.gen_random_bytes(32));

alter table public.attendance_sessions add column max_accuracy_m integer not null default 50
  check (max_accuracy_m between 1 and 100);

create function campus_private.attendance_mac(target uuid, slot bigint)
returns text language sql stable set search_path = '' as $$
  select encode(extensions.hmac(convert_to('kampusone.attendance.v1:'||target||':'||slot,'UTF8'),
    secret,'sha256'),'hex') from campus_private.attendance_qr_key;
$$;
revoke all on function campus_private.attendance_mac(uuid,bigint) from public,anon,authenticated,service_role;

create function public.open_attendance(target_class uuid, meeting_number integer, duration_minutes integer,
  center_lat double precision, center_lon double precision, radius integer, max_accuracy integer default 50)
returns uuid language plpgsql security definer set search_path = '' as $$
declare meeting uuid; result uuid; observed timestamptz; recipient uuid;
begin
  if not coalesce(campus_private.teaches(target_class),false) then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  if (meeting_number between 1 and 16 and duration_minutes between 1 and 180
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
  insert into public.class_meetings(class_id,number) values(target_class,meeting_number)
    on conflict(class_id,number) do nothing;
  select id into strict meeting from public.class_meetings where class_id=target_class and number=meeting_number;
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

create function public.close_attendance(target_session uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions%rowtype; observed timestamptz;
begin
  select * into s from public.attendance_sessions where id=target_session for update;
  if not coalesce(campus_private.teaches(s.class_id),false) then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  observed := clock_timestamp();
  if s.closed_at is not null then return; end if;
  if observed>=s.ends_at then raise exception 'session_inactive' using errcode='23514'; end if;
  update public.attendance_sessions set closed_at=observed where id=s.id;
end
$$;

create function public.issue_attendance_qr(target_session uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions%rowtype; observed timestamptz; slot bigint;
begin
  select * into s from public.attendance_sessions where id=target_session;
  if not coalesce(campus_private.teaches(s.class_id),false) then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  observed := clock_timestamp();
  if s.closed_at is not null or observed<s.starts_at or observed>=s.ends_at then
    raise exception 'session_inactive' using errcode='23514';
  end if;
  slot := floor(extract(epoch from observed-s.starts_at)/30);
  return jsonb_build_object(
    'token','v1.'||s.id||'.'||slot||'.'||campus_private.attendance_mac(s.id,slot),
    'server_now',observed,
    'expires_at',least(s.ends_at,s.starts_at+((slot+1)*30)*interval '1 second'));
end
$$;

create function public.submit_attendance(target_session uuid, qr_token text, gps_lat double precision,
  gps_lon double precision, accuracy_m double precision, sampled_at timestamptz)
returns uuid language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions%rowtype; observed timestamptz; slot bigint;
begin
  if campus_private.actor_role() is distinct from 'student' then
    raise exception 'attendance_forbidden' using errcode='42501';
  end if;
  select * into s from public.attendance_sessions where id=target_session for update;
  if not found or not coalesce(campus_private.enrolled(s.class_id),false) then
    raise exception 'not_enrolled' using errcode='42501';
  end if;
  observed := clock_timestamp();
  if s.closed_at is not null then raise exception 'attendance_closed' using errcode='23514'; end if;
  if observed<s.starts_at or observed>=s.ends_at then
    raise exception 'session_inactive' using errcode='23514';
  end if;
  if qr_token is null or length(qr_token)>120 or qr_token !~
      ('^v1[.]'||s.id||'[.][0-9]{1,6}[.][a-f0-9]{64}$') then
    raise exception 'attendance_token' using errcode='22023';
  end if;
  slot := split_part(qr_token,'.',3)::bigint;
  if sha256(convert_to(split_part(qr_token,'.',4),'UTF8')) <>
      sha256(convert_to(campus_private.attendance_mac(s.id,slot),'UTF8')) then
    raise exception 'attendance_token' using errcode='22023';
  end if;
  if slot<>floor(extract(epoch from observed-s.starts_at)/30) then
    raise exception 'expired_qr_slot' using errcode='23514';
  end if;
  if (accuracy_m > 0 and accuracy_m <= s.max_accuracy_m) is not true then
    raise exception 'attendance_accuracy' using errcode='22023';
  end if;
  if (sampled_at between observed-interval '45 seconds' and observed+interval '5 seconds') is not true then
    raise exception 'attendance_location_age' using errcode='22023';
  end if;
  return public.record_verified_attendance(s.id,campus_private.actor(),slot,gps_lat,gps_lon);
exception when unique_violation then
  raise exception 'attendance_duplicate' using errcode='23505';
end
$$;

create function public.attendance_overview()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('server_now',statement_timestamp(),'classes',coalesce(jsonb_agg(
    jsonb_build_object('id',c.id,'title',course.name,
      'size',(select count(*) from public.class_enrollments e where e.class_id=c.id),
      'reports',coalesce((select jsonb_agg(jsonb_build_object(
        'number',m.number,'session',to_jsonb(s),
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

revoke all on function public.open_attendance(uuid,integer,integer,double precision,double precision,integer,integer),
  public.close_attendance(uuid),public.issue_attendance_qr(uuid),
  public.submit_attendance(uuid,text,double precision,double precision,double precision,timestamptz),
  public.attendance_overview() from public,anon,authenticated,service_role;
grant execute on function public.open_attendance(uuid,integer,integer,double precision,double precision,integer,integer),
  public.close_attendance(uuid),public.issue_attendance_qr(uuid),
  public.submit_attendance(uuid,text,double precision,double precision,double precision,timestamptz),
  public.attendance_overview() to authenticated;

do $$
begin
  if exists(select 1 from pg_publication where pubname='supabase_realtime') then
    alter publication supabase_realtime add table public.attendance_sessions,public.attendance_records;
  end if;
end
$$;
commit;
