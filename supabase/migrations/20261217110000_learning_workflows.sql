begin;

-- E-learning workflows: lecturers publish materials, assignments and class
-- announcements; students mark materials studied and hand in assignments;
-- lecturers grade with feedback. Clients still only read the learning
-- tables. Every write goes through the functions below.
-- Numbered for the e-learning unit of Stage 4.

-- Storage. E-learning files go straight from the app to three private
-- buckets, guarded per path. This replaces the Stage 3 rule that private
-- buckets are served by the backend for these three buckets only: avatars,
-- letter input and issued letters stay backend-only.
-- The app names objects; the functions below accept no other shape:
--   campus-materials, campus-assignments: <class>/<file uuid>[.ext]
--   campus-submissions:                   <class>/<student>/<file uuid>[.ext]
-- The name the user picked is kept in attachment_objects.filename.
alter policy campus_objects_backend_only on storage.objects
  using (bucket_id not in ('campus-avatars','campus-letter-input','campus-issued'))
  with check (bucket_id not in ('campus-avatars','campus-letter-input','campus-issued'));

-- Documents, spreadsheets, slides, plain text, images, zip and mp4. Types a
-- browser runs as active content, such as HTML and SVG, are left out.
update storage.buckets
set allowed_mime_types = array[
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-powerpoint',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/vnd.ms-excel',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/vnd.oasis.opendocument.text',
  'application/vnd.oasis.opendocument.presentation',
  'application/vnd.oasis.opendocument.spreadsheet',
  'application/zip',
  'text/plain',
  'text/csv',
  'image/png',
  'image/jpeg',
  'image/webp',
  'image/gif',
  'video/mp4'
]
where id in ('campus-materials','campus-assignments','campus-submissions');

-- The class an e-learning object belongs to, or null for any other bucket or
-- path shape.
create function campus_private.learning_object_class(target_bucket text, target_path text)
returns uuid language sql immutable set search_path = '' as $$
  select case
    when target_bucket in ('campus-materials','campus-assignments') and target_path ~
      '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(\.[a-z0-9]{1,10})?$'
      then left(target_path,36)::uuid
    when target_bucket='campus-submissions' and target_path ~
      '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(\.[a-z0-9]{1,10})?$'
      then left(target_path,36)::uuid
  end
$$;
revoke all on function campus_private.learning_object_class(text,text) from public, anon, authenticated;
grant execute on function campus_private.learning_object_class(text,text) to authenticated;

-- The student folder of a submission object, or null.
create function campus_private.learning_object_owner(target_bucket text, target_path text)
returns uuid language sql immutable set search_path = '' as $$
  select case
    when target_bucket='campus-submissions'
      and campus_private.learning_object_class(target_bucket,target_path) is not null
      then substr(target_path,38,36)::uuid
  end
$$;
revoke all on function campus_private.learning_object_owner(text,text) from public, anon, authenticated;
grant execute on function campus_private.learning_object_owner(text,text) to authenticated;

-- Upload: the class lecturer into the class folder of the materials and
-- assignments buckets; an enrolled student into their own folder of the
-- class in the submissions bucket.
create function campus_private.can_write_learning_object(target_bucket text, target_path text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(case
    when target_bucket in ('campus-materials','campus-assignments') then
      campus_private.teaches(campus_private.learning_object_class(target_bucket,target_path))
    when target_bucket='campus-submissions' then
      campus_private.learning_object_owner(target_bucket,target_path)=(select campus_private.actor())
      and campus_private.enrolled(campus_private.learning_object_class(target_bucket,target_path))
  end,false)
$$;
revoke all on function campus_private.can_write_learning_object(text,text) from public, anon, authenticated;
grant execute on function campus_private.can_write_learning_object(text,text) to authenticated;

-- Read: material and assignment files by the class lecturer, and by enrolled
-- students once a published item carries them; submission files by their
-- student and the class lecturer.
create function campus_private.can_read_learning_object(target_bucket text, target_path text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(case
    when target_bucket in ('campus-materials','campus-assignments') then
      campus_private.teaches(campus_private.learning_object_class(target_bucket,target_path))
      or exists (
        select 1 from public.attachment_objects f
        join public.learning_materials m on m.attachment_id=f.id
        where target_bucket='campus-materials' and f.bucket=target_bucket and f.object_path=target_path
          and m.published_at<=now() and campus_private.enrolled(m.class_id)
      )
      or exists (
        select 1 from public.attachment_objects f
        join public.assignments a on a.attachment_id=f.id
        where target_bucket='campus-assignments' and f.bucket=target_bucket and f.object_path=target_path
          and a.published_at<=now() and campus_private.enrolled(a.class_id)
      )
    when target_bucket='campus-submissions' then
      campus_private.learning_object_owner(target_bucket,target_path)=(select campus_private.actor())
      or campus_private.teaches(campus_private.learning_object_class(target_bucket,target_path))
  end,false)
$$;
revoke all on function campus_private.can_read_learning_object(text,text) from public, anon, authenticated;
grant execute on function campus_private.can_read_learning_object(text,text) to authenticated;

-- Delete: only the uploader, and only while no attachment row names the
-- object, which covers a failed save and a file the functions released.
create function campus_private.can_remove_learning_object(target_bucket text, target_path text, target_owner text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(
    target_owner=(select campus_private.actor())::text
    and campus_private.learning_object_class(target_bucket,target_path) is not null
    and not exists (
      select 1 from public.attachment_objects f where f.bucket=target_bucket and f.object_path=target_path
    ),false)
$$;
revoke all on function campus_private.can_remove_learning_object(text,text,text) from public, anon, authenticated;
grant execute on function campus_private.can_remove_learning_object(text,text,text) to authenticated;

-- No update policy: an object cannot be overwritten, moved or upserted.
create policy learning_objects_read on storage.objects for select to authenticated
using (
  bucket_id in ('campus-materials','campus-assignments','campus-submissions')
  and campus_private.can_read_learning_object(bucket_id,name)
);
create policy learning_objects_upload on storage.objects for insert to authenticated
with check (
  bucket_id in ('campus-materials','campus-assignments','campus-submissions')
  and owner_id=(select auth.uid())::text
  and campus_private.can_write_learning_object(bucket_id,name)
);
create policy learning_objects_remove on storage.objects for delete to authenticated
using (
  bucket_id in ('campus-materials','campus-assignments','campus-submissions')
  and campus_private.can_remove_learning_object(bucket_id,name,owner_id)
);

-- Clients read the attachment rows of e-learning files they may download,
-- and their own uploads. Other buckets stay hidden.
grant select on public.attachment_objects to authenticated;
create policy attachment_objects_learning_read on public.attachment_objects for select to authenticated
using (
  bucket in ('campus-materials','campus-assignments','campus-submissions')
  and (owner_id=(select campus_private.actor()) or campus_private.can_read_learning_object(bucket,object_path))
);

-- Drops an attachment row its owner no longer uses anywhere and returns the
-- object path, so the app can delete the object. Null when the row is not
-- the releaser's, is still used, or is gone.
create function campus_private.release_learning_file(target_attachment uuid, releaser uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare
  released text;
begin
  delete from public.attachment_objects f
  where f.id=target_attachment and f.owner_id=releaser
    and f.bucket in ('campus-materials','campus-assignments','campus-submissions')
    and not exists (select 1 from public.learning_materials m where m.attachment_id=f.id)
    and not exists (select 1 from public.assignments a where a.attachment_id=f.id)
    and not exists (select 1 from public.assignment_submissions s where s.attachment_id=f.id)
    and not exists (select 1 from public.letter_requests r where r.attachment_id=f.id)
    and not exists (select 1 from public.issued_letters i where i.attachment_id=f.id)
  returning f.object_path into released;
  return released;
end
$$;
revoke all on function campus_private.release_learning_file(uuid,uuid) from public, anon, authenticated;

-- Registers an uploaded object. Size and type come from the Storage row, not
-- from the client.
create function campus_private.register_learning_file(
  target_bucket text, target_path text, file_name text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  clean_name text := btrim(coalesce(file_name,''));
  object_owner text;
  object_meta jsonb;
  allowed text[];
  file_size bigint;
  file_type text;
  registered uuid;
  registered_owner uuid;
begin
  if actor is null or not campus_private.can_write_learning_object(target_bucket,target_path) then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  if length(clean_name) not between 1 and 200 or clean_name ~ '[/\\[:cntrl:]]' then
    raise exception 'learning_file_invalid' using errcode='22023';
  end if;
  select o.owner_id,o.metadata into object_owner,object_meta
  from storage.objects o where o.bucket_id=target_bucket and o.name=target_path
  order by o.created_at desc limit 1;
  if not found or object_owner is distinct from actor::text then
    raise exception 'learning_file_missing' using errcode='22023';
  end if;
  select b.allowed_mime_types into allowed from storage.buckets b where b.id=target_bucket;
  file_size := case when object_meta->>'size' ~ '^[0-9]{1,12}$' then (object_meta->>'size')::bigint end;
  file_type := lower(btrim(split_part(coalesce(object_meta->>'mimetype',''),';',1)));
  if file_size is null or file_size not between 1 and 10485760 or file_type=''
     or (allowed is not null and not file_type=any(allowed)) then
    raise exception 'learning_file_invalid' using errcode='22023';
  end if;
  insert into public.attachment_objects(owner_id,bucket,object_path,filename,media_type,size_bytes)
  values(actor,target_bucket,target_path,clean_name,file_type,file_size)
  on conflict (bucket,object_path) do nothing
  returning id into registered;
  if registered is null then
    select f.id,f.owner_id into registered,registered_owner
    from public.attachment_objects f where f.bucket=target_bucket and f.object_path=target_path;
    if registered_owner is distinct from actor then
      raise exception 'learning_access_denied' using errcode='42501';
    end if;
  end if;
  return registered;
end
$$;
revoke all on function campus_private.register_learning_file(text,text,text) from public, anon, authenticated;
grant execute on function campus_private.register_learning_file(text,text,text) to authenticated;

create function public.register_learning_file(target_bucket text, target_path text, file_name text)
returns uuid language sql security invoker set search_path = '' as $$
  select campus_private.register_learning_file(target_bucket,target_path,file_name)
$$;
revoke all on function public.register_learning_file(text,text,text) from public, anon, authenticated;
grant execute on function public.register_learning_file(text,text,text) to authenticated;

-- Lecturer: create or edit a material, assignment or class announcement in
-- meeting 1 to 16 of a class they teach. The meeting row is created when
-- missing. An item keeps its kind and class. Publishing notifies enrolled
-- students each time an item goes from draft to published. Returns the item
-- id and the path of a replaced file this lecturer uploaded, for the app to
-- delete.
create function campus_private.save_learning_item(
  target_item uuid, item_kind text, target_class uuid, meeting_number integer,
  item_title text, item_body text, material_format text, item_link text,
  item_attachment uuid, item_due timestamptz, item_maximum numeric, item_publish boolean
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  clean_title text := btrim(coalesce(item_title,''));
  clean_body text := btrim(coalesce(item_body,''));
  clean_link text := nullif(btrim(coalesce(item_link,'')),'');
  clean_maximum numeric := round(item_maximum,2);
  item_bucket text := case item_kind when 'material' then 'campus-materials' when 'assignment' then 'campus-assignments' end;
  meeting uuid;
  saved uuid;
  previous_attachment uuid;
  was_published timestamptz;
  published timestamptz;
  released text;
begin
  if actor is null or target_class is null or not campus_private.teaches(target_class) then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  if item_kind is null or item_kind not in ('material','assignment','announcement')
     or meeting_number is null or meeting_number not between 1 and 16
     or length(clean_title) not between 1 and 200
     or length(clean_body) not between 1 and 10000
     or (clean_link is not null and (length(clean_link)>2000 or clean_link !~ '^https?://[^\s/?#]+([/?#]\S*)?$'))
     or (item_kind='material' and (material_format is null
         or material_format not in ('text','document','link','video')
         or (material_format in ('link','video') and clean_link is null)))
     or (item_kind='assignment' and (item_due is null or clean_maximum is null
         or not clean_maximum between 0.01 and 999999))
     or (item_kind='announcement' and item_attachment is not null) then
    raise exception 'learning_item_invalid' using errcode='22023';
  end if;

  if target_item is not null then
    if item_kind='material' then
      select m.attachment_id,m.published_at into previous_attachment,was_published
      from public.learning_materials m where m.id=target_item and m.class_id=target_class for update;
    elsif item_kind='assignment' then
      select a.attachment_id,a.published_at into previous_attachment,was_published
      from public.assignments a where a.id=target_item and a.class_id=target_class for update;
      if found and exists (
        select 1 from public.assignment_submissions s where s.assignment_id=target_item and s.score>clean_maximum
      ) then raise exception 'learning_maximum_below_score' using errcode='23514'; end if;
    else
      select c.published_at into was_published
      from public.class_announcements c where c.id=target_item and c.class_id=target_class for update;
    end if;
    if not found then
      raise exception 'learning_access_denied' using errcode='42501';
    end if;
  end if;

  if item_attachment is not null and item_attachment is distinct from previous_attachment then
    perform 1 from public.attachment_objects f
    where f.id=item_attachment and f.owner_id=actor and f.bucket=item_bucket
      and campus_private.learning_object_class(f.bucket,f.object_path)=target_class
    for update;
    if not found
       or exists (select 1 from public.learning_materials m where m.attachment_id=item_attachment)
       or exists (select 1 from public.assignments a where a.attachment_id=item_attachment) then
      raise exception 'learning_attachment_invalid' using errcode='22023';
    end if;
  end if;

  insert into public.class_meetings(class_id,number) values(target_class,meeting_number)
  on conflict (class_id,number) do nothing;
  select m.id into meeting from public.class_meetings m where m.class_id=target_class and m.number=meeting_number;

  published := case when coalesce(item_publish,false) then coalesce(was_published,now()) end;
  if item_kind='material' then
    if target_item is null then
      insert into public.learning_materials(class_id,meeting_id,title,description,kind,external_url,attachment_id,published_at)
      values(target_class,meeting,clean_title,clean_body,material_format,clean_link,item_attachment,published)
      returning id into saved;
    else
      update public.learning_materials
      set meeting_id=meeting,title=clean_title,description=clean_body,kind=material_format,
          external_url=clean_link,attachment_id=item_attachment,published_at=published
      where id=target_item returning id into saved;
    end if;
  elsif item_kind='assignment' then
    if target_item is null then
      insert into public.assignments(class_id,meeting_id,title,instructions,max_score,due_at,published_at,attachment_id)
      values(target_class,meeting,clean_title,clean_body,clean_maximum,item_due,published,item_attachment)
      returning id into saved;
    else
      update public.assignments
      set meeting_id=meeting,title=clean_title,instructions=clean_body,max_score=clean_maximum,
          due_at=item_due,published_at=published,attachment_id=item_attachment
      where id=target_item returning id into saved;
    end if;
  else
    if target_item is null then
      insert into public.class_announcements(class_id,meeting_id,title,body,published_at)
      values(target_class,meeting,clean_title,clean_body,published)
      returning id into saved;
    else
      update public.class_announcements
      set meeting_id=meeting,title=clean_title,body=clean_body,published_at=published
      where id=target_item returning id into saved;
    end if;
  end if;

  if previous_attachment is not null and previous_attachment is distinct from item_attachment then
    released := campus_private.release_learning_file(previous_attachment,actor);
  end if;
  if published is not null and was_published is null then
    perform campus_private.emit_notice(
      e.student_id,'learning','learningPublished',saved,
      jsonb_build_object('class_id',target_class,'kind',item_kind,'title',clean_title),
      'learning-published:'||saved||':'||extract(epoch from published)
    ) from public.class_enrollments e where e.class_id=target_class;
  end if;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(actor,'learning.save',saved,jsonb_build_object('kind',item_kind,'published',published is not null));
  return jsonb_build_object('id',saved,'released',released);
end
$$;
revoke all on function campus_private.save_learning_item(uuid,text,uuid,integer,text,text,text,text,uuid,timestamptz,numeric,boolean) from public, anon, authenticated;
grant execute on function campus_private.save_learning_item(uuid,text,uuid,integer,text,text,text,text,uuid,timestamptz,numeric,boolean) to authenticated;

create function public.save_learning_item(
  target_item uuid, item_kind text, target_class uuid, meeting_number integer,
  item_title text, item_body text, material_format text default null, item_link text default null,
  item_attachment uuid default null, item_due timestamptz default null, item_maximum numeric default null,
  item_publish boolean default false
) returns jsonb language sql security invoker set search_path = '' as $$
  select campus_private.save_learning_item(target_item,item_kind,target_class,meeting_number,item_title,
    item_body,material_format,item_link,item_attachment,item_due,item_maximum,item_publish)
$$;
revoke all on function public.save_learning_item(uuid,text,uuid,integer,text,text,text,text,uuid,timestamptz,numeric,boolean) from public, anon, authenticated;
grant execute on function public.save_learning_item(uuid,text,uuid,integer,text,text,text,text,uuid,timestamptz,numeric,boolean) to authenticated;

-- Lecturer: delete an item of a class they teach. A material that a student
-- marked studied, or an assignment with a submission, stays: the lecturer
-- can switch it to draft instead, so student records are kept. Returns the
-- path of the released file, if any.
create function campus_private.delete_learning_item(item_kind text, target_item uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  item_class uuid;
  item_attachment uuid;
  released text;
begin
  if item_kind='material' then
    select m.class_id,m.attachment_id into item_class,item_attachment
    from public.learning_materials m where m.id=target_item for update;
  elsif item_kind='assignment' then
    select a.class_id,a.attachment_id into item_class,item_attachment
    from public.assignments a where a.id=target_item for update;
  elsif item_kind='announcement' then
    select c.class_id into item_class from public.class_announcements c where c.id=target_item for update;
  end if;
  if actor is null or item_class is null or not campus_private.teaches(item_class) then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  if item_kind='material' then
    if exists (select 1 from public.learning_progress p where p.material_id=target_item) then
      raise exception 'learning_item_in_use' using errcode='23514';
    end if;
    delete from public.learning_materials m where m.id=target_item;
  elsif item_kind='assignment' then
    if exists (select 1 from public.assignment_submissions s where s.assignment_id=target_item) then
      raise exception 'learning_item_in_use' using errcode='23514';
    end if;
    delete from public.assignments a where a.id=target_item;
  else
    delete from public.class_announcements c where c.id=target_item;
  end if;
  if item_attachment is not null then
    released := campus_private.release_learning_file(item_attachment,actor);
  end if;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(actor,'learning.delete',target_item,jsonb_build_object('kind',item_kind));
  return released;
end
$$;
revoke all on function campus_private.delete_learning_item(text,uuid) from public, anon, authenticated;
grant execute on function campus_private.delete_learning_item(text,uuid) to authenticated;

create function public.delete_learning_item(item_kind text, target_item uuid)
returns text language sql security invoker set search_path = '' as $$
  select campus_private.delete_learning_item(item_kind,target_item)
$$;
revoke all on function public.delete_learning_item(text,uuid) from public, anon, authenticated;
grant execute on function public.delete_learning_item(text,uuid) to authenticated;

-- Student: mark a published material of their class as studied. Marking
-- twice keeps the first time. Returns whether this call marked it.
create function campus_private.mark_learning_material(target_material uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  material_class uuid;
  enrollment uuid;
  marked integer;
begin
  select m.class_id into material_class from public.learning_materials m
  where m.id=target_material and m.published_at<=now();
  if actor is not null and campus_private.actor_role()='student' then
    select e.id into enrollment from public.class_enrollments e
    where e.class_id=material_class and e.student_id=actor;
  end if;
  if enrollment is null then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  insert into public.learning_progress(material_id,enrollment_id,class_id)
  values(target_material,enrollment,material_class)
  on conflict (material_id,enrollment_id) do nothing;
  get diagnostics marked = row_count;
  return marked>0;
end
$$;
revoke all on function campus_private.mark_learning_material(uuid) from public, anon, authenticated;
grant execute on function campus_private.mark_learning_material(uuid) to authenticated;

create function public.mark_learning_material(target_material uuid)
returns boolean language sql security invoker set search_path = '' as $$
  select campus_private.mark_learning_material(target_material)
$$;
revoke all on function public.mark_learning_material(uuid) from public, anon, authenticated;
grant execute on function public.mark_learning_material(uuid) to authenticated;

-- Student: hand in or revise an assignment of their class with a file they
-- uploaded to their submissions folder. The checks run in the order the
-- demo uses: closed (unpublished or past the deadline), then graded. The
-- submissions_validate trigger checks again. Returns the path of the
-- replaced file, if any.
create function campus_private.submit_assignment(target_assignment uuid, submission_attachment uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  task_class uuid;
  task_due timestamptz;
  enrollment uuid;
  previous_attachment uuid;
  previous_graded timestamptz;
  released text;
begin
  select a.class_id,a.due_at into task_class,task_due from public.assignments a
  where a.id=target_assignment and a.published_at<=now() for share;
  if actor is not null and campus_private.actor_role()='student' then
    select e.id into enrollment from public.class_enrollments e
    where e.class_id=task_class and e.student_id=actor;
  end if;
  if enrollment is null then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  select s.attachment_id,s.graded_at into previous_attachment,previous_graded
  from public.assignment_submissions s
  where s.assignment_id=target_assignment and s.enrollment_id=enrollment for update;
  if task_due<clock_timestamp() then
    raise exception 'assignment_closed' using errcode='23514';
  end if;
  if previous_graded is not null then
    raise exception 'submission_graded' using errcode='23514';
  end if;
  perform 1 from public.attachment_objects f
  where f.id=submission_attachment and f.owner_id=actor and f.bucket='campus-submissions'
    and campus_private.learning_object_class(f.bucket,f.object_path)=task_class
    and campus_private.learning_object_owner(f.bucket,f.object_path)=actor
  for update;
  if not found or exists (
    select 1 from public.assignment_submissions s
    where s.attachment_id=submission_attachment
      and (s.assignment_id,s.enrollment_id)<>(target_assignment,enrollment)
  ) then
    raise exception 'submission_attachment_invalid' using errcode='22023';
  end if;
  insert into public.assignment_submissions(assignment_id,enrollment_id,class_id,attachment_id)
  values(target_assignment,enrollment,task_class,submission_attachment)
  on conflict (assignment_id,enrollment_id) do update
  set attachment_id=excluded.attachment_id,submitted_at=clock_timestamp();
  if previous_attachment is not null and previous_attachment<>submission_attachment then
    released := campus_private.release_learning_file(previous_attachment,actor);
  end if;
  insert into public.audit_logs(actor_id,action,entity_id)
  values(actor,'learning.submit',target_assignment);
  return released;
end
$$;
revoke all on function campus_private.submit_assignment(uuid,uuid) from public, anon, authenticated;
grant execute on function campus_private.submit_assignment(uuid,uuid) to authenticated;

create function public.submit_assignment(target_assignment uuid, submission_attachment uuid)
returns text language sql security invoker set search_path = '' as $$
  select campus_private.submit_assignment(target_assignment,submission_attachment)
$$;
revoke all on function public.submit_assignment(uuid,uuid) from public, anon, authenticated;
grant execute on function public.submit_assignment(uuid,uuid) to authenticated;

-- Lecturer: grade a submission of a class they teach, from 0 to the maximum,
-- with optional feedback. Grading again is allowed and notifies again. A
-- graded submission is locked for the student by the trigger.
create function campus_private.grade_submission(
  target_assignment uuid, target_enrollment uuid, submission_score numeric, submission_feedback text
) returns void language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
  task_class uuid;
  task_title text;
  task_maximum numeric;
  clean_feedback text := btrim(coalesce(submission_feedback,''));
  student uuid;
begin
  select a.class_id,a.title,a.max_score into task_class,task_title,task_maximum
  from public.assignments a where a.id=target_assignment for share;
  if actor is null or task_class is null or not campus_private.teaches(task_class) then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  if submission_score is null or not round(submission_score,2) between 0 and task_maximum
     or length(clean_feedback)>2000 then
    raise exception 'learning_grade_invalid' using errcode='22023';
  end if;
  update public.assignment_submissions s
  set score=round(submission_score,2),feedback=nullif(clean_feedback,''),graded_at=now()
  where s.assignment_id=target_assignment and s.enrollment_id=target_enrollment;
  if not found then
    raise exception 'learning_grade_invalid' using errcode='22023';
  end if;
  select e.student_id into student from public.class_enrollments e where e.id=target_enrollment;
  perform campus_private.emit_notice(
    student,'learning','feedback',target_assignment,
    jsonb_build_object('class_id',task_class,'title',task_title),
    'learning-feedback:'||target_assignment||':'||target_enrollment||':'||extract(epoch from clock_timestamp())
  );
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(actor,'learning.grade',target_assignment,jsonb_build_object('enrollment_id',target_enrollment));
end
$$;
revoke all on function campus_private.grade_submission(uuid,uuid,numeric,text) from public, anon, authenticated;
grant execute on function campus_private.grade_submission(uuid,uuid,numeric,text) to authenticated;

create function public.grade_submission(
  target_assignment uuid, target_enrollment uuid, submission_score numeric, submission_feedback text default ''
) returns void language sql security invoker set search_path = '' as $$
  select campus_private.grade_submission(target_assignment,target_enrollment,submission_score,submission_feedback)
$$;
revoke all on function public.grade_submission(uuid,uuid,numeric,text) from public, anon, authenticated;
grant execute on function public.grade_submission(uuid,uuid,numeric,text) to authenticated;

-- The app undoes a registration when the save or submit that needed the
-- file fails. Returns the object path to delete, or null.
create function campus_private.discard_learning_file(target_attachment uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := campus_private.actor();
begin
  if actor is null then
    raise exception 'learning_access_denied' using errcode='42501';
  end if;
  return campus_private.release_learning_file(target_attachment,actor);
end
$$;
revoke all on function campus_private.discard_learning_file(uuid) from public, anon, authenticated;
grant execute on function campus_private.discard_learning_file(uuid) to authenticated;

create function public.discard_learning_file(target_attachment uuid)
returns text language sql security invoker set search_path = '' as $$
  select campus_private.discard_learning_file(target_attachment)
$$;
revoke all on function public.discard_learning_file(uuid) from public, anon, authenticated;
grant execute on function public.discard_learning_file(uuid) to authenticated;

commit;
