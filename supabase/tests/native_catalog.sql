select current_setting('server_version') as postgres_version;
select count(*) as migrations from supabase_migrations.schema_migrations
where version like '20261216%' or version='20261217000001';
select count(*) as campus_tables, count(*) filter (where c.relrowsecurity) as rls_enabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname in ('public','campus_private') and c.relkind='r';
select count(*) as campus_policies
from pg_policies
where schemaname in ('public','campus_private') or policyname='campus_objects_backend_only';
select count(*) as campus_functions
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','campus_private') and not exists (
  select 1 from pg_depend d where d.classid='pg_proc'::regclass
  and d.objid=p.oid and d.deptype='e'
);
select count(*) as campus_triggers
from pg_trigger t join pg_class c on c.oid=t.tgrelid
join pg_namespace n on n.oid=c.relnamespace
where n.nspname in ('public','campus_private') and not t.tgisinternal;
select count(*) as private_buckets from storage.buckets where id like 'campus-%' and not public;
select count(*) as campus_realtime_tables from pg_publication_tables
where pubname='supabase_realtime' and schemaname in ('public','campus_private');

do $$
begin
  assert (select count(*) from public.students) = 3;
  assert (select count(*) from public.lecturers) = 2;
  assert (select count(*) from public.profiles where role='admin') = 1;
  assert (select count(*) from public.profiles p join auth.users u on u.id=p.id
    where u.email like 'stage3-%@kampusone.invalid') = 6;
  assert (select count(*) from public.class_enrollments) = 3;
  assert (select count(*) from public.bills where paid_at is not null) = 1;
  assert (select count(*) from public.bills where paid_at is null) = 1;
end
$$;
