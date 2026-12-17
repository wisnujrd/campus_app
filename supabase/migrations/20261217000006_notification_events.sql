begin;

-- Realtime lets the inbox react to notices emitted by server RPCs. RLS still
-- decides which rows a subscriber can receive.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.notifications;
  end if;
exception when duplicate_object then null;
end
$$;

-- Assignment deadlines are time based, so no server event exists when they
-- enter the next 24 hours. The student's inbox asks the server to create the
-- missing notice; the dedupe key includes the deadline so a moved deadline
-- can notify again.
create function public.sync_my_deadline_notices()
returns integer language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  task record;
  created integer := 0;
begin
  if actor is null or campus_private.actor_role() is distinct from 'student' then
    return 0;
  end if;
  for task in
    select a.id, a.title, a.due_at
    from public.assignments a
    join public.class_enrollments e on e.class_id = a.class_id
    where e.student_id = actor
      and a.published_at is not null and a.published_at <= clock_timestamp()
      and a.due_at > clock_timestamp()
      and a.due_at <= clock_timestamp() + interval '1 day'
      and not exists (
        select 1 from public.assignment_submissions s
        where s.assignment_id = a.id and s.enrollment_id = e.id
      )
  loop
    insert into public.notifications(
      recipient_id, category, event_key, entity_id, payload, dedupe_key)
    values (
      actor, 'learning', 'deadline', task.id,
      jsonb_build_object('status', task.title, 'title', task.title,
        'due_at', task.due_at),
      'deadline:' || task.id || ':' ||
        extract(epoch from task.due_at)::bigint)
    on conflict (recipient_id, dedupe_key) do nothing;
    if found then created := created + 1; end if;
  end loop;
  return created;
end
$$;
revoke all on function public.sync_my_deadline_notices()
  from public, anon, authenticated;
grant execute on function public.sync_my_deadline_notices() to authenticated;

commit;
