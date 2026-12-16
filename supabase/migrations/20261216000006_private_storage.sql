begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values
  ('campus-avatars','campus-avatars',false,10485760,array['image/jpeg','image/png','image/webp']),
  ('campus-materials','campus-materials',false,10485760,null),
  ('campus-assignments','campus-assignments',false,10485760,null),
  ('campus-submissions','campus-submissions',false,10485760,null),
  ('campus-letter-input','campus-letter-input',false,10485760,null),
  ('campus-issued','campus-issued',false,10485760,array['application/pdf']);

-- Scoped restriction also protects these buckets in projects with permissive legacy policies.
-- Collect authorization and validate bytes in the service before upload or signed URL issuance.
create policy campus_objects_backend_only on storage.objects
  as restrictive for all to anon, authenticated
  using (bucket_id not in ('campus-avatars','campus-materials','campus-assignments',
                           'campus-submissions','campus-letter-input','campus-issued'))
  with check (bucket_id not in ('campus-avatars','campus-materials','campus-assignments',
                                'campus-submissions','campus-letter-input','campus-issued'));
commit;
