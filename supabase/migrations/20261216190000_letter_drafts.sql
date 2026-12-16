begin;

-- Students write letter requests only through this function: a new draft, or
-- new text for a draft or revision they own. Status changes, submitting
-- included, stay with change_letter_status, so its rules and notices apply.
-- Numbered after 20261216000014 of the stage-4-integration branch.
create function campus_private.save_letter(
  request uuid, letter_type text, letter_purpose text, letter_extra text, submit boolean
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  letter public.letter_requests%rowtype;
  saved uuid;
begin
  if actor is null or not exists (select 1 from public.students s where s.id=actor) then
    raise exception 'letter_access_denied' using errcode='42501';
  end if;
  if length(btrim(coalesce(letter_purpose,''))) not between 1 and 500 or
     length(btrim(coalesce(letter_extra,''))) not between 1 and 500 then
    raise exception 'letter_invalid' using errcode='22023';
  end if;

  if request is null then
    if not exists (select 1 from public.letter_types t where t.code=letter_type and t.active) then
      raise exception 'letter_invalid' using errcode='22023';
    end if;
    insert into public.letter_requests(student_id,type_code,purpose,extra)
    values(actor,letter_type,btrim(letter_purpose),btrim(letter_extra))
    returning id into saved;
    insert into public.letter_status_history(request_id,actor_id,status)
    values(saved,actor,'draft');
  else
    select * into letter from public.letter_requests r where r.id=request for update;
    if not found or letter.student_id<>actor then
      raise exception 'letter_access_denied' using errcode='42501';
    end if;
    if letter.status not in ('draft','revision') or letter.type_code<>letter_type then
      raise exception 'letter_transition_invalid' using errcode='23514';
    end if;
    update public.letter_requests
    set purpose=btrim(letter_purpose),extra=btrim(letter_extra),updated_at=now()
    where id=letter.id;
    saved := letter.id;
  end if;

  insert into public.audit_logs(actor_id,action,entity_id)
  values(actor,'letter.save',saved);
  if submit then
    perform campus_private.change_letter_status(saved,'submitted','');
  end if;
  return saved;
end
$$;
revoke all on function campus_private.save_letter(uuid,text,text,text,boolean) from public, anon, authenticated;
grant execute on function campus_private.save_letter(uuid,text,text,text,boolean) to authenticated;

create function public.save_letter(
  request uuid, letter_type text, letter_purpose text, letter_extra text, submit boolean default false
) returns uuid language sql security invoker set search_path = '' as $$
  select campus_private.save_letter(request,letter_type,letter_purpose,letter_extra,submit)
$$;
revoke all on function public.save_letter(uuid,text,text,text,boolean) from public, anon, authenticated;
grant execute on function public.save_letter(uuid,text,text,text,boolean) to authenticated;

commit;
