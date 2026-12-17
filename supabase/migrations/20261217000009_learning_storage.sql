begin;
create function public.learning_upload_scope(target uuid, purpose text, assignment uuid)
returns text language plpgsql security definer set search_path='' as $$
begin
  if purpose in ('material','assignment') and assignment is null and campus_private.teaches(target) then
    return case when purpose='material' then 'campus-materials' else 'campus-assignments' end;
  elsif purpose='submission' and campus_private.enrolled(target) and exists(
    select 1 from public.assignments a where a.id=assignment and a.class_id=target
      and a.published_at<=clock_timestamp() and a.due_at>clock_timestamp()
      and not exists(select 1 from public.assignment_submissions x where x.assignment_id=a.id
        and campus_private.owns_enrollment(x.enrollment_id) and x.graded_at is not null)
  ) then return 'campus-submissions';
  end if;
  raise exception 'learning_forbidden' using errcode='42501';
end
$$;

create function public.register_learning_upload(target uuid, purpose text, assignment uuid, object_key text, display_name text)
returns uuid language plpgsql security definer set search_path='' as $$
declare
  bucket_name text := public.learning_upload_scope(target,purpose,assignment);
  prefix text := target||'/'||campus_private.actor()||'/'||coalesce(assignment::text,'general')||'/';
  details jsonb; result uuid; bytes integer; mime text;
begin
  if (length(display_name) between 1 and 150) is not true or display_name ~ '[[:cntrl:]/\\]'
    or object_key is null or left(object_key,length(prefix))<>prefix
    or substr(object_key,length(prefix)+1) !~ '^[0-9a-f-]{36}\.[a-z0-9]{2,5}$'
  then raise exception 'learning_file_invalid' using errcode='22023'; end if;
  select metadata into details from storage.objects where bucket_id=bucket_name and name=object_key;
  bytes := (details->>'size')::integer;
  mime := details->>'mimetype';
  if (bytes between 1 and 10485760 and mime in (
    'application/pdf','image/png','image/jpeg','text/plain','application/zip',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  )) is not true then raise exception 'learning_file_invalid' using errcode='22023'; end if;
  insert into public.attachment_objects(owner_id,bucket,object_path,filename,media_type,size_bytes,learning_class_id,learning_assignment_id)
    values(campus_private.actor(),bucket_name,object_key,display_name,mime,bytes,target,assignment)
    on conflict(bucket,object_path) do nothing returning id into result;
  if result is null then
    select id into strict result from public.attachment_objects where bucket=bucket_name
      and object_path=object_key and owner_id=campus_private.actor();
  end if;
  return result;
end
$$;

create function public.learning_download_scope(file_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare f public.attachment_objects%rowtype;
begin
  select * into f from public.attachment_objects where id=file_id;
  if f.bucket in ('campus-materials','campus-assignments','campus-submissions') and (
    exists(select 1 from public.learning_materials m where m.attachment_id=f.id
      and (campus_private.teaches(m.class_id) or (m.published_at<=statement_timestamp() and campus_private.enrolled(m.class_id))))
    or exists(select 1 from public.assignments a where a.attachment_id=f.id
      and (campus_private.teaches(a.class_id) or (a.published_at<=statement_timestamp() and campus_private.enrolled(a.class_id))))
    or exists(select 1 from public.assignment_submissions s where s.attachment_id=f.id
      and (campus_private.teaches(s.class_id) or campus_private.owns_enrollment(s.enrollment_id)))
  ) then return jsonb_build_object('bucket',f.bucket,'path',f.object_path,'name',f.filename); end if;
  raise exception 'learning_forbidden' using errcode='42501';
end
$$;

revoke all on function public.learning_upload_scope(uuid,text,uuid),
  public.register_learning_upload(uuid,text,uuid,text,text),public.learning_download_scope(uuid)
  from public,anon,authenticated,service_role;
grant execute on function public.learning_upload_scope(uuid,text,uuid),
  public.register_learning_upload(uuid,text,uuid,text,text),public.learning_download_scope(uuid) to authenticated;
commit;
