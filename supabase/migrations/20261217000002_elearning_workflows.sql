begin;

-- Learning activity rows get an update time for ordering and drafts.
alter table public.learning_materials
  add column updated_at timestamptz not null default now();
alter table public.assignments
  add column updated_at timestamptz not null default now();
alter table public.class_announcements
  add column updated_at timestamptz not null default now();

-- Attachments remain private. Authenticated users may read only metadata
-- belonging to an activity, submission, letter or owned upload they can see.
create function campus_private.can_read_attachment(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.attachment_objects a
    where a.id = target and (
      a.owner_id = campus_private.actor()
      or campus_private.is_admin()
      or exists (
        select 1 from public.learning_materials m
        where m.attachment_id = a.id and (
          campus_private.teaches(m.class_id)
          or (m.published_at <= now() and campus_private.enrolled(m.class_id))
        )
      )
      or exists (
        select 1 from public.assignments t
        where t.attachment_id = a.id and (
          campus_private.teaches(t.class_id)
          or (t.published_at <= now() and campus_private.enrolled(t.class_id))
        )
      )
      or exists (
        select 1 from public.assignment_submissions s
        where s.attachment_id = a.id and (
          campus_private.teaches(s.class_id)
          or campus_private.owns_enrollment(s.enrollment_id)
        )
      )
      or exists (
        select 1 from public.letter_requests lr
        where lr.attachment_id = a.id and (
          campus_private.is_admin() or lr.student_id = campus_private.actor()
        )
      )
      or exists (
        select 1 from public.issued_letters il
        join public.letter_requests lr on lr.id = il.request_id
        where il.attachment_id = a.id and lr.status = 'issued'
          and (campus_private.is_admin() or lr.student_id = campus_private.actor())
      )
    )
  )
$$;
revoke all on function campus_private.can_read_attachment(uuid) from public, anon, authenticated;
grant execute on function campus_private.can_read_attachment(uuid) to authenticated;

grant select on public.attachment_objects to authenticated;
create policy attachment_objects_read on public.attachment_objects
  for select to authenticated
  using (campus_private.can_read_attachment(id));

-- Register metadata after a server-issued signed upload. The object path is
-- scoped to the actor; the role decides which bucket may receive files.
create function public.register_my_attachment(
  target_bucket text, target_path text, target_filename text,
  target_media_type text, target_size integer
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  actor_role public.campus_role := campus_private.actor_role();
  saved uuid;
begin
  if actor is null then
    raise exception 'active_profile_required' using errcode = '42501';
  end if;
  if target_bucket is null or target_bucket not in (
      'campus-avatars','campus-materials','campus-assignments',
      'campus-submissions','campus-letter-input','campus-issued')
     or target_path is null or length(target_path) not between 3 and 500
     or left(target_path,1) = '/' or position('..' in target_path) > 0
     or position(E'\\' in target_path) > 0
     or left(target_path, length(actor::text) + 1) <> actor::text || '/'
     or target_filename is null or length(btrim(target_filename)) not between 1 and 255
     or target_media_type is null or length(btrim(target_media_type)) not between 1 and 150
     or target_size is null or target_size not between 1 and 10485760 then
    raise exception 'attachment_invalid' using errcode = '22023';
  end if;
  if target_bucket in ('campus-materials','campus-assignments') and actor_role <> 'lecturer' then
    raise exception 'attachment_forbidden' using errcode = '42501';
  end if;
  if target_bucket in ('campus-submissions','campus-letter-input') and actor_role <> 'student' then
    raise exception 'attachment_forbidden' using errcode = '42501';
  end if;
  if target_bucket = 'campus-issued' and actor_role <> 'admin' then
    raise exception 'attachment_forbidden' using errcode = '42501';
  end if;
  insert into public.attachment_objects(owner_id, bucket, object_path, filename, media_type, size_bytes)
  values (actor, target_bucket, target_path, btrim(target_filename), btrim(target_media_type), target_size)
  returning id into saved;
  return saved;
end
$$;
revoke all on function public.register_my_attachment(text,text,text,text,integer)
  from public, anon, authenticated;
grant execute on function public.register_my_attachment(text,text,text,text,integer) to authenticated;

-- A lecturer creates or edits a material, assignment or class announcement in
-- one class they teach. Publishing sends one notice per enrolled student.
create function public.save_learning_item(
  target_id uuid, target_class uuid, item_kind text, meeting_number integer,
  item_title text, item_body text, material_format text default null,
  external_url text default null, is_published boolean default true,
  deadline timestamptz default null, maximum numeric default null,
  attachment uuid default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  saved uuid;
  meeting uuid;
  expected_bucket text;
  was_published boolean := false;
  now_time timestamptz := clock_timestamp();
  clean_title text := btrim(coalesce(item_title, ''));
  clean_body text := btrim(coalesce(item_body, ''));
  clean_url text := nullif(btrim(coalesce(external_url, '')), '');
  clean_format text;
  publish_time timestamptz;
begin
  if actor is null or not coalesce(campus_private.teaches(target_class), false) then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  if item_kind is null or item_kind not in ('material','assignment','announcement')
     or meeting_number is null or meeting_number not between 1 and 16
     or clean_title = '' or length(clean_title) > 300
     or clean_body = '' or length(clean_body) > 20000 then
    raise exception 'learning_invalid' using errcode = '22023';
  end if;
  if clean_url is not null and clean_url !~ '^https?://[^ /]+' then
    raise exception 'learning_invalid' using errcode = '22023';
  end if;

  if item_kind = 'material' then
    clean_format := coalesce(material_format, 'text');
    if clean_format not in ('text','document','link','video')
       or (clean_format in ('link','video') and clean_url is null) then
      raise exception 'learning_invalid' using errcode = '22023';
    end if;
    expected_bucket := 'campus-materials';
  elsif item_kind = 'assignment' then
    if deadline is null or maximum is null or maximum <> maximum
       or maximum <= 0 or maximum > 999999 then
      raise exception 'learning_invalid' using errcode = '22023';
    end if;
    expected_bucket := 'campus-assignments';
  else
    expected_bucket := null;
  end if;

  if attachment is not null then
    if expected_bucket is null or not exists (
      select 1 from public.attachment_objects a
      where a.id = attachment and a.owner_id = actor and a.bucket = expected_bucket
    ) then
      raise exception 'learning_attachment_invalid' using errcode = '22023';
    end if;
  end if;

  insert into public.class_meetings(class_id, number)
  values (target_class, meeting_number)
  on conflict (class_id, number) do nothing;
  select id into strict meeting from public.class_meetings
  where class_id = target_class and number = meeting_number;

  if target_id is null then
    publish_time := case when coalesce(is_published, true) then now_time else null end;
    if item_kind = 'material' then
      insert into public.learning_materials(
        class_id, meeting_id, title, description, kind, external_url,
        attachment_id, published_at, updated_at)
      values (target_class, meeting, clean_title, clean_body, clean_format,
        clean_url, attachment, publish_time, now_time)
      returning id into saved;
    elsif item_kind = 'assignment' then
      insert into public.assignments(
        class_id, meeting_id, title, instructions, max_score, due_at,
        published_at, attachment_id, updated_at)
      values (target_class, meeting, clean_title, clean_body, maximum,
        deadline, publish_time, attachment, now_time)
      returning id into saved;
    else
      insert into public.class_announcements(
        class_id, meeting_id, title, body, published_at, updated_at)
      values (target_class, meeting, clean_title, clean_body, publish_time, now_time)
      returning id into saved;
    end if;
  else
    if item_kind = 'material' then
      select coalesce(published_at is not null, false) into was_published
      from public.learning_materials
      where id = target_id and class_id = target_class for update;
      if not found then raise exception 'learning_not_found' using errcode = '22023'; end if;
      publish_time := case when coalesce(is_published, true)
        then coalesce((select published_at from public.learning_materials where id = target_id), now_time)
        else null end;
      update public.learning_materials
      set meeting_id = meeting, title = clean_title, description = clean_body,
          kind = clean_format, external_url = clean_url, attachment_id = attachment,
          published_at = publish_time, updated_at = now_time
      where id = target_id;
    elsif item_kind = 'assignment' then
      select coalesce(published_at is not null, false) into was_published
      from public.assignments
      where id = target_id and class_id = target_class for update;
      if not found then raise exception 'learning_not_found' using errcode = '22023'; end if;
      if exists (
        select 1 from public.assignment_submissions s
        where s.assignment_id = target_id and s.score > maximum
      ) then
        raise exception 'learning_invalid' using errcode = '22023';
      end if;
      publish_time := case when coalesce(is_published, true)
        then coalesce((select published_at from public.assignments where id = target_id), now_time)
        else null end;
      update public.assignments
      set meeting_id = meeting, title = clean_title, instructions = clean_body,
          max_score = maximum, due_at = deadline, published_at = publish_time,
          attachment_id = attachment, updated_at = now_time
      where id = target_id;
    else
      select coalesce(published_at is not null, false) into was_published
      from public.class_announcements
      where id = target_id and class_id = target_class for update;
      if not found then raise exception 'learning_not_found' using errcode = '22023'; end if;
      publish_time := case when coalesce(is_published, true)
        then coalesce((select published_at from public.class_announcements where id = target_id), now_time)
        else null end;
      update public.class_announcements
      set meeting_id = meeting, title = clean_title, body = clean_body,
          published_at = publish_time, updated_at = now_time
      where id = target_id;
    end if;
    saved := target_id;
  end if;

  if coalesce(is_published, true) and not was_published then
    insert into public.notifications(
      recipient_id, category, event_key, entity_id, payload, dedupe_key)
    select e.student_id, 'learning', 'learningPublished', saved,
      jsonb_build_object('status', clean_title, 'title', clean_title, 'kind', item_kind),
      'learning-published:' || saved
    from public.class_enrollments e
    join public.profiles p on p.id = e.student_id and p.active
    where e.class_id = target_class
    on conflict (recipient_id, dedupe_key) do nothing;
  end if;

  insert into public.audit_logs(actor_id, action, entity_id, details)
  values (actor, 'learning.save', saved,
    jsonb_build_object('kind', item_kind, 'published', coalesce(is_published, true)));
  return saved;
end
$$;
revoke all on function public.save_learning_item(
  uuid, uuid, text, integer, text, text, text, text, boolean, timestamptz, numeric, uuid)
  from public, anon, authenticated;
grant execute on function public.save_learning_item(
  uuid, uuid, text, integer, text, text, text, text, boolean, timestamptz, numeric, uuid)
  to authenticated;

create function public.delete_learning_item(target_id uuid, item_kind text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  target_class uuid;
begin
  if campus_private.actor() is null or item_kind is null
     or item_kind not in ('material','assignment','announcement') then
    raise exception 'learning_invalid' using errcode = '22023';
  end if;
  if item_kind = 'material' then
    select class_id into target_class from public.learning_materials where id = target_id for update;
  elsif item_kind = 'assignment' then
    select class_id into target_class from public.assignments where id = target_id for update;
  else
    select class_id into target_class from public.class_announcements where id = target_id for update;
  end if;
  if target_class is null then
    raise exception 'learning_not_found' using errcode = '22023';
  end if;
  if not coalesce(campus_private.teaches(target_class), false) then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  if item_kind = 'material' then
    delete from public.learning_progress where material_id = target_id;
    delete from public.learning_materials where id = target_id;
  elsif item_kind = 'assignment' then
    if exists (select 1 from public.assignment_submissions where assignment_id = target_id) then
      raise exception 'learning_has_submissions' using errcode = '23514';
    end if;
    delete from public.assignments where id = target_id;
  else
    delete from public.class_announcements where id = target_id;
  end if;
  insert into public.audit_logs(actor_id, action, entity_id, details)
  values (campus_private.actor(), 'learning.delete', target_id,
    jsonb_build_object('kind', item_kind));
end
$$;
revoke all on function public.delete_learning_item(uuid,text) from public, anon, authenticated;
grant execute on function public.delete_learning_item(uuid,text) to authenticated;

create function public.mark_learning_material(material uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  target_class uuid;
  enrollment uuid;
begin
  if campus_private.actor_role() is distinct from 'student' then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  select m.class_id into target_class
  from public.learning_materials m
  where m.id = material and m.published_at is not null and m.published_at <= clock_timestamp();
  if target_class is null then
    raise exception 'learning_not_found' using errcode = '22023';
  end if;
  select e.id into enrollment from public.class_enrollments e
  where e.class_id = target_class and e.student_id = campus_private.actor();
  if enrollment is null then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  insert into public.learning_progress(material_id, enrollment_id, class_id)
  values (material, enrollment, target_class)
  on conflict (material_id, enrollment_id) do nothing;
end
$$;
revoke all on function public.mark_learning_material(uuid) from public, anon, authenticated;
grant execute on function public.mark_learning_material(uuid) to authenticated;

create function public.submit_learning_assignment(assignment uuid, attachment uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  task public.assignments%rowtype;
  enrollment uuid;
  previous public.assignment_submissions%rowtype;
  observed timestamptz := clock_timestamp();
begin
  if actor is null or campus_private.actor_role() is distinct from 'student' then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  select * into task from public.assignments a where a.id = assignment for share;
  if not found then
    raise exception 'learning_not_found' using errcode = '22023';
  end if;
  select e.id into enrollment from public.class_enrollments e
  where e.class_id = task.class_id and e.student_id = actor;
  if enrollment is null then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  if task.published_at is null or task.published_at > observed then
    raise exception 'learning_unpublished' using errcode = '23514';
  end if;
  if task.due_at < observed then
    raise exception 'learning_deadline' using errcode = '23514';
  end if;
  if attachment is null or not exists (
    select 1 from public.attachment_objects f
    where f.id = attachment and f.owner_id = actor and f.bucket = 'campus-submissions'
  ) then
    raise exception 'learning_attachment_invalid' using errcode = '22023';
  end if;
  select * into previous from public.assignment_submissions s
  where s.assignment_id = assignment and s.enrollment_id = enrollment for update;
  if found and previous.graded_at is not null then
    raise exception 'learning_graded' using errcode = '23514';
  end if;
  if found then
    update public.assignment_submissions
    set attachment_id = attachment, submitted_at = observed
    where assignment_id = assignment and enrollment_id = enrollment;
  else
    insert into public.assignment_submissions(
      assignment_id, enrollment_id, class_id, attachment_id, submitted_at)
    values (assignment, enrollment, task.class_id, attachment, observed);
  end if;
end
$$;
revoke all on function public.submit_learning_assignment(uuid,uuid) from public, anon, authenticated;
grant execute on function public.submit_learning_assignment(uuid,uuid) to authenticated;

create function public.grade_learning_submission(
  assignment uuid, target_enrollment uuid, score_value numeric,
  grade_feedback text default ''
) returns void language plpgsql security definer set search_path = '' as $$
declare
  task public.assignments%rowtype;
  student_id uuid;
  clean_feedback text := btrim(coalesce(grade_feedback, ''));
begin
  select * into task from public.assignments a where a.id = assignment;
  if not found then
    raise exception 'learning_not_found' using errcode = '22023';
  end if;
  if campus_private.actor() is null
     or not coalesce(campus_private.teaches(task.class_id), false) then
    raise exception 'learning_forbidden' using errcode = '42501';
  end if;
  if score_value is null or score_value::text = 'NaN'
     or score_value < 0 or score_value > task.max_score then
    raise exception 'learning_invalid' using errcode = '22023';
  end if;
  select e.student_id into student_id from public.assignment_submissions s
  join public.class_enrollments e on e.id = s.enrollment_id and e.class_id = task.class_id
  where s.assignment_id = task.id and s.enrollment_id = target_enrollment;
  if student_id is null then
    raise exception 'learning_submission_missing' using errcode = '22023';
  end if;
  update public.assignment_submissions
  set score = score_value, feedback = clean_feedback, graded_at = clock_timestamp()
  where assignment_id = task.id and enrollment_id = target_enrollment;
  perform campus_private.emit_notice(
    student_id, 'learning', 'feedback', task.id,
    jsonb_build_object('status', task.title, 'title', task.title),
    'learning-feedback:' || task.id || ':' || target_enrollment);
  insert into public.audit_logs(actor_id, action, entity_id, details)
  values (campus_private.actor(), 'learning.grade', task.id,
    jsonb_build_object('enrollment_id', target_enrollment, 'score', score_value));
end
$$;
revoke all on function public.grade_learning_submission(uuid,uuid,numeric,text)
  from public, anon, authenticated;
grant execute on function public.grade_learning_submission(uuid,uuid,numeric,text) to authenticated;

commit;
