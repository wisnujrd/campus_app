begin;

-- Students start and control their own simulated tuition transactions. The
-- final status still goes through apply_verified_payment, the same trusted
-- entry point a gateway adapter uses, so a client cannot declare a bill paid.
create function public.start_my_payment(target_bill uuid, payment_method text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  bill public.bills%rowtype;
  pending public.payments%rowtype;
  created uuid;
  observed timestamptz := clock_timestamp();
begin
  if actor is null or campus_private.actor_role() is distinct from 'student' then
    raise exception 'payment_forbidden' using errcode = '42501';
  end if;
  if payment_method is null or payment_method not in ('va','qris') then
    raise exception 'payment_method_invalid' using errcode = '22023';
  end if;
  select * into bill from public.bills b
  where b.id = target_bill and b.student_id = actor for update;
  if not found then
    raise exception 'bill_forbidden' using errcode = '42501';
  end if;
  if bill.paid_at is not null then
    raise exception 'bill_paid' using errcode = '23514';
  end if;

  for pending in
    select p.* from public.payments p
    where p.bill_id = bill.id and p.status = 'pending'
    order by p.created_at
  loop
    if pending.expires_at <= observed then
      perform public.apply_verified_payment(
        pending.id, 'expired:' || pending.id, 'expired');
    else
      return pending.id;
    end if;
  end loop;
  if exists (
    select 1 from public.payments p
    where p.bill_id = bill.id and p.status = 'success'
  ) then
    raise exception 'bill_paid' using errcode = '23514';
  end if;

  insert into public.payments(
    bill_id, amount_rp, method, status, checkout_key, expires_at)
  values (
    bill.id, bill.amount_rp, payment_method, 'pending', gen_random_uuid(),
    observed + interval '15 minutes')
  returning id into created;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values (actor,'payment.start',created,
    jsonb_build_object('method',payment_method));
  return created;
end
$$;
revoke all on function public.start_my_payment(uuid,text)
  from public, anon, authenticated;
grant execute on function public.start_my_payment(uuid,text) to authenticated;

create function public.check_my_payment(target_payment uuid)
returns public.payment_status
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  tx public.payments%rowtype;
  observed timestamptz := clock_timestamp();
begin
  if actor is null then
    raise exception 'payment_forbidden' using errcode = '42501';
  end if;
  select p.* into tx from public.payments p
  join public.bills b on b.id = p.bill_id
  where p.id = target_payment and b.student_id = actor
  for update of p;
  if not found then
    raise exception 'payment_forbidden' using errcode = '42501';
  end if;
  if tx.status = 'pending' and tx.expires_at <= observed then
    perform public.apply_verified_payment(
      tx.id, 'expired:' || tx.id, 'expired');
    return 'expired';
  end if;
  return tx.status;
end
$$;
revoke all on function public.check_my_payment(uuid)
  from public, anon, authenticated;
grant execute on function public.check_my_payment(uuid) to authenticated;

create function public.cancel_my_payment(target_payment uuid)
returns public.payment_status
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  tx public.payments%rowtype;
  observed timestamptz := clock_timestamp();
begin
  if actor is null then
    raise exception 'payment_forbidden' using errcode = '42501';
  end if;
  select p.* into tx from public.payments p
  join public.bills b on b.id = p.bill_id
  where p.id = target_payment and b.student_id = actor
  for update of p;
  if not found then
    raise exception 'payment_forbidden' using errcode = '42501';
  end if;
  if tx.status = 'pending' then
    if tx.expires_at <= observed then
      perform public.apply_verified_payment(
        tx.id, 'expired:' || tx.id, 'expired');
      return 'expired';
    end if;
    perform public.apply_verified_payment(
      tx.id, 'cancel:' || tx.id, 'cancelled');
    return 'cancelled';
  end if;
  return tx.status;
end
$$;
revoke all on function public.cancel_my_payment(uuid)
  from public, anon, authenticated;
grant execute on function public.cancel_my_payment(uuid) to authenticated;

commit;
