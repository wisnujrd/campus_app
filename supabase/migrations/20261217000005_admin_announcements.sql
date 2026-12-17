begin;

create function public.publish_announcement(
  announcement_title text, announcement_body text, target public.campus_role
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  clean_title text := btrim(coalesce(announcement_title, ''));
  clean_body text := btrim(coalesce(announcement_body, ''));
  saved uuid;
begin
  if actor is null or not campus_private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  if target is null or clean_title = '' or length(clean_title) > 300
     or clean_body = '' or length(clean_body) > 20000 then
    raise exception 'announcement_invalid' using errcode = '22023';
  end if;
  insert into public.announcements(
    author_id, target_role, title, body, published_at)
  values (actor, target, clean_title, clean_body, clock_timestamp())
  returning id into saved;
  insert into public.notifications(
    recipient_id, category, event_key, entity_id, payload, dedupe_key)
  select p.id, 'academic', 'adminAnnouncement', saved,
    jsonb_build_object(
      'status', clean_title || E'\n' || clean_body,
      'title', clean_title),
    'announcement:' || saved
  from public.profiles p
  where p.role = target and p.active
  on conflict (recipient_id, dedupe_key) do nothing;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values (actor,'announcement.publish',saved,
    jsonb_build_object('target',target));
  return saved;
end
$$;
revoke all on function public.publish_announcement(text,text,public.campus_role)
  from public, anon, authenticated;
grant execute on function public.publish_announcement(text,text,public.campus_role)
  to authenticated;

create function public.withdraw_announcement(target uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
begin
  if actor is null or not campus_private.is_admin() then
    raise exception 'admin_required' using errcode = '42501';
  end if;
  update public.announcements
  set withdrawn_at = clock_timestamp()
  where id = target and withdrawn_at is null;
  if not found then
    raise exception 'announcement_not_found' using errcode = '22023';
  end if;
  insert into public.audit_logs(actor_id,action,entity_id)
  values (actor,'announcement.withdraw',target);
end
$$;
revoke all on function public.withdraw_announcement(uuid)
  from public, anon, authenticated;
grant execute on function public.withdraw_announcement(uuid) to authenticated;

commit;
