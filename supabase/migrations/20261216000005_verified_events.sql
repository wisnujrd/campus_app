begin;

create function public.apply_verified_payment(
  target_payment uuid, event_key text, outcome public.payment_status
) returns public.payment_status language plpgsql security definer set search_path = '' as $$
declare
  tx public.payments%rowtype;
  bill public.bills%rowtype;
  previous campus_private.gateway_events%rowtype;
  accepted_at timestamptz;
begin
  if event_key is null or btrim(event_key)='' or outcome is null or outcome='pending' then
    raise exception 'invalid_payment_event' using errcode='22023';
  end if;
  -- Serialize replays sharing an external event key before taking row locks.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(event_key,0));
  select * into previous from campus_private.gateway_events g
    where g.event_key=apply_verified_payment.event_key;
  if found then
    if previous.payment_id<>target_payment or previous.outcome<>outcome then
      raise exception 'payment_event_mismatch' using errcode='23514';
    end if;
    return previous.outcome;
  end if;
  select p.* into tx from public.payments p where p.id=target_payment for update;
  if not found then raise exception 'payment_not_found' using errcode='22023'; end if;
  select b.* into strict bill from public.bills b where b.id=tx.bill_id for update;
  accepted_at := clock_timestamp();
  if tx.status<>'pending' then
    if tx.status<>outcome then raise exception 'payment_already_final' using errcode='23514'; end if;
  else
    if (outcome='expired') <> (accepted_at>=tx.expires_at) or
       (outcome='success' and bill.paid_at is not null) then
      raise exception 'payment_transition_invalid' using errcode='23514';
    end if;
    update public.payments set status=outcome,finished_at=accepted_at where id=tx.id;
    if outcome='success' then
      update public.bills set paid_at=accepted_at where id=bill.id;
    end if;
    perform campus_private.emit_notice(bill.student_id,'payment','payment',tx.id,
      jsonb_build_object('status',outcome),'payment-final:'||tx.id);
    insert into public.audit_logs(action,entity_id,details)
    values('payment.final',tx.id,jsonb_build_object('status',outcome));
  end if;
  insert into campus_private.gateway_events(event_key,payment_id,outcome)
  values(event_key,target_payment,outcome);
  return outcome;
end
$$;
revoke all on function public.apply_verified_payment(uuid,text,public.payment_status) from public, anon, authenticated, service_role;
grant execute on function public.apply_verified_payment(uuid,text,public.payment_status) to service_role;
revoke insert,update,delete on public.payments,public.bills from service_role;
grant insert (id,student_id,semester_id,amount_rp,due_on) on public.bills to service_role;
grant update (amount_rp,due_on) on public.bills to service_role;
grant insert (id,bill_id,amount_rp,method,checkout_key,gateway_reference,expires_at) on public.payments to service_role;
grant update (gateway_reference) on public.payments to service_role;

create function public.record_verified_attendance(
  target_session uuid, verified_student uuid, verified_slot bigint, submitted_latitude double precision, submitted_longitude double precision
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  session public.attendance_sessions%rowtype;
  enrollment uuid;
  result_id uuid;
  observed_at timestamptz;
  distance_m double precision;
begin
  -- This RPC accepts claims only from the trusted QR verification service.
  select * into session from public.attendance_sessions s where s.id=target_session for update;
  if not found then raise exception 'unknown_session' using errcode='22023'; end if;
  observed_at := clock_timestamp();
  if session.closed_at is not null or observed_at<session.starts_at or observed_at>=session.ends_at then
    raise exception 'session_inactive' using errcode='23514';
  end if;
  if verified_slot is null or verified_slot<>floor(extract(epoch from observed_at-session.starts_at)/30) then
    raise exception 'expired_qr_slot' using errcode='23514';
  end if;
  select e.id into enrollment from public.class_enrollments e
    join public.profiles p on p.id=e.student_id and p.active and p.role='student'
    where e.student_id=verified_student and e.class_id=session.class_id;
  if enrollment is null then raise exception 'not_enrolled' using errcode='42501'; end if;
  if submitted_latitude is null or not (submitted_latitude between -90 and 90) or
     submitted_longitude is null or not (submitted_longitude between -180 and 180) then
    raise exception 'invalid_location' using errcode='22023';
  end if;
  distance_m := 6371000 * acos(greatest(-1.0,least(1.0,
    sin(radians(session.latitude::double precision))*sin(radians(submitted_latitude))
    + cos(radians(session.latitude::double precision))*cos(radians(submitted_latitude))
      *cos(radians(submitted_longitude-session.longitude::double precision)))));
  if distance_m>session.radius_m then raise exception 'outside_geofence' using errcode='23514'; end if;
  insert into public.attendance_records(session_id,meeting_id,class_id,enrollment_id,checked_at)
  values(session.id,session.meeting_id,session.class_id,enrollment,observed_at) returning id into result_id;
  perform campus_private.emit_notice(verified_student,'attendance','attendanceRecorded',session.id,
    jsonb_build_object('meeting_id',session.meeting_id),'attendance:'||result_id);
  return result_id;
end
$$;
revoke all on function public.record_verified_attendance(uuid,uuid,bigint,double precision,double precision) from public, anon, authenticated, service_role;
grant execute on function public.record_verified_attendance(uuid,uuid,bigint,double precision,double precision) to service_role;
revoke insert,update,delete on public.attendance_records from service_role;

create function campus_private.capture_letter_identity() returns trigger
language plpgsql set search_path = '' as $$
begin
  select jsonb_build_object('full_name',p.full_name,'nim',s.nim,'program',sp.name)
  into strict new.identity_snapshot
  from public.students s join public.profiles p on p.id=s.id
  join public.study_programs sp on sp.id=s.program_id where s.id=new.student_id;
  return new;
end
$$;
revoke all on function campus_private.capture_letter_identity() from public, anon, authenticated;
create trigger letter_capture_identity before insert on public.letter_requests
for each row execute function campus_private.capture_letter_identity();

create function campus_private.change_letter_status(
  request uuid, target public.letter_status, note text
) returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  letter public.letter_requests%rowtype;
  history_id uuid;
  snapshot jsonb;
begin
  if actor is null then raise exception 'active_profile_required' using errcode='42501'; end if;
  select * into letter from public.letter_requests r where r.id=request for update;
  if not found or (not campus_private.is_admin() and letter.student_id<>actor) then
    raise exception 'letter_access_denied' using errcode='42501';
  end if;
  if target is null or not (case when campus_private.is_admin() then
      (letter.status='submitted' and target='review') or
      (letter.status='review' and target in ('revision','approved','rejected')) or
      (letter.status='approved' and target='issued')
    else
      (letter.status in ('draft','revision') and target='submitted') or
      (letter.status in ('draft','submitted','revision') and target='cancelled')
    end) or (target in ('revision','rejected') and coalesce(btrim(note),'')='') then
    raise exception 'letter_transition_invalid' using errcode='23514';
  end if;

  if target='issued' then
    snapshot := letter.identity_snapshot || jsonb_build_object(
      'purpose',letter.purpose,'extra',letter.extra,'type',letter.type_code
    );
    insert into public.issued_letters(request_id,issuer_id,serial_number,snapshot,simulation)
    values(letter.id,actor,'SIM/'||letter.id,snapshot,true);
  end if;

  update public.letter_requests set status=target,updated_at=now() where id=letter.id;
  insert into public.letter_status_history(request_id,actor_id,status,note)
  values(letter.id,actor,target,coalesce(btrim(note),'')) returning id into history_id;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(actor,'letter.transition',letter.id,jsonb_build_object('status',target,'history_id',history_id));
  perform campus_private.emit_notice(letter.student_id,'letters','letter',letter.id,
    jsonb_build_object('status',target),'letter-status:'||history_id);
  if target='submitted' then
    insert into public.notifications(recipient_id,category,event_key,entity_id,payload,dedupe_key)
    select p.id,'letters','letter',letter.id,jsonb_build_object('status',target),'letter-status:'||history_id
    from public.profiles p where p.role='admin' and p.active
    on conflict (recipient_id,dedupe_key) do nothing;
  end if;
end
$$;
revoke all on function campus_private.change_letter_status(uuid,public.letter_status,text) from public, anon, authenticated;
grant execute on function campus_private.change_letter_status(uuid,public.letter_status,text) to authenticated;
create function public.transition_letter(request uuid,target public.letter_status,note text default '')
returns void language sql security invoker set search_path = '' as $$
  select campus_private.change_letter_status(request,target,note)
$$;
revoke all on function public.transition_letter(uuid,public.letter_status,text) from public, anon, authenticated;
grant execute on function public.transition_letter(uuid,public.letter_status,text) to authenticated;
revoke insert,update,delete on public.issued_letters,public.letter_status_history from service_role;
revoke update,delete on public.letter_requests from service_role;
grant update (purpose,extra,attachment_id,updated_at) on public.letter_requests to service_role;
commit;
