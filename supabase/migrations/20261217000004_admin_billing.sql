begin;

-- Administration writes bills through one validated RPC. A bill with any
-- transaction keeps its identity and amount; only its due date may move.
create function public.admin_save_bill(
  target_id uuid, target_student uuid, target_semester uuid,
  amount_rp bigint, due_on date
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  old public.bills%rowtype;
  saved uuid;
begin
  if actor is null or not campus_private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if target_student is null or target_semester is null or due_on is null
     or amount_rp is null or amount_rp <= 0
     or not exists (
       select 1 from public.students s
       join public.profiles p on p.id = s.id
       where s.id = target_student
     )
     or not exists (select 1 from public.semesters s where s.id = target_semester) then
    raise exception 'bill_invalid' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.bills b
    where b.student_id = target_student and b.semester_id = target_semester
      and b.id is distinct from target_id
  ) then
    raise exception 'bill_duplicate' using errcode = '23505';
  end if;

  if target_id is null then
    insert into public.bills(student_id,semester_id,amount_rp,due_on)
    values (target_student,target_semester,amount_rp,due_on)
    returning id into saved;
  else
    select * into old from public.bills b where b.id = target_id for update;
    if not found then
      raise exception 'bill_not_found' using errcode = '22023';
    end if;
    if old.paid_at is not null and (
      old.student_id <> target_student
      or old.semester_id <> target_semester
      or old.amount_rp <> amount_rp
    ) then
      raise exception 'bill_in_use' using errcode = '23514';
    end if;
    if exists (select 1 from public.payments p where p.bill_id = old.id) and (
      old.student_id <> target_student
      or old.semester_id <> target_semester
      or old.amount_rp <> amount_rp
    ) then
      raise exception 'bill_in_use' using errcode = '23514';
    end if;
    update public.bills
    set student_id = target_student, semester_id = target_semester,
        amount_rp = amount_rp, due_on = due_on
    where id = old.id;
    saved := old.id;
  end if;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values (actor,'bill.save',saved,
    jsonb_build_object('student_id',target_student,'semester_id',target_semester,
      'amount_rp',amount_rp,'due_on',due_on));
  return saved;
end
$$;
revoke all on function public.admin_save_bill(uuid,uuid,uuid,bigint,date)
  from public, anon, authenticated;
grant execute on function public.admin_save_bill(uuid,uuid,uuid,bigint,date)
  to authenticated;

-- Local reconciliation/simulation for an administrator. A real deployment
-- would call apply_verified_payment from the gateway webhook instead.
create function public.admin_settle_payment(
  target_payment uuid, outcome public.payment_status
) returns public.payment_status language plpgsql security definer
set search_path = '' as $$
begin
  if campus_private.actor() is null or not campus_private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if outcome is null or outcome = 'pending' then
    raise exception 'payment_outcome_invalid' using errcode = '22023';
  end if;
  return public.apply_verified_payment(
    target_payment, 'admin:' || outcome::text || ':' || target_payment, outcome);
end
$$;
revoke all on function public.admin_settle_payment(uuid,public.payment_status)
  from public, anon, authenticated;
grant execute on function public.admin_settle_payment(uuid,public.payment_status)
  to authenticated;

commit;
