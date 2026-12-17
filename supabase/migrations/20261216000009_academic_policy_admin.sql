begin;

create function public.set_academic_policy(
  term uuid, max_sks integer, opens_at timestamptz, closes_at timestamptz,
  change_deadline timestamptz, pass_score numeric
) returns void language plpgsql security definer set search_path = '' as $$
declare actor uuid := campus_private.actor();
begin
  if not campus_private.is_admin() then
    raise exception 'admin_required' using errcode='42501';
  end if;
  if (opens_at is null) <> (closes_at is null) or (change_deadline is not null and closes_at is null) then
    raise exception 'invalid_academic_window' using errcode='23514';
  end if;
  insert into public.academic_policies
    (semester_id,max_credits,submission_opens_at,submission_closes_at,changes_close_at,minimum_pass_score)
  values (term,max_sks,opens_at,closes_at,change_deadline,pass_score)
  on conflict (semester_id) do update set
    max_credits=excluded.max_credits, submission_opens_at=excluded.submission_opens_at,
    submission_closes_at=excluded.submission_closes_at, changes_close_at=excluded.changes_close_at,
    minimum_pass_score=excluded.minimum_pass_score;
  insert into public.audit_logs(actor_id,action,entity_id) values(actor,'academic_policy.update',term);
end
$$;
revoke all on function public.set_academic_policy(uuid,integer,timestamptz,timestamptz,timestamptz,numeric) from public, anon, authenticated;
grant execute on function public.set_academic_policy(uuid,integer,timestamptz,timestamptz,timestamptz,numeric) to authenticated;
revoke insert,update on public.academic_policies from service_role;

commit;
