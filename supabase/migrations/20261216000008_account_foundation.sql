begin;

create table public.academic_policies (
  semester_id uuid primary key references public.semesters(id),
  max_credits smallint not null default 9 check (max_credits between 1 and 36),
  submission_opens_at timestamptz,
  submission_closes_at timestamptz,
  changes_close_at timestamptz,
  minimum_pass_score numeric(5,2) not null default 60 check (minimum_pass_score between 0 and 100),
  check (submission_closes_at >= submission_opens_at),
  check (changes_close_at >= submission_closes_at)
);
insert into public.academic_policies(semester_id) select id from public.semesters;
alter table public.academic_policies enable row level security;
revoke all on public.academic_policies from public, anon, authenticated;
grant select on public.academic_policies to authenticated;
grant select, insert, update on public.academic_policies to service_role;
create policy academic_policies_read on public.academic_policies
  for select to authenticated using ((select campus_private.actor()) is not null);

create function public.manage_campus_account(
  actor_id uuid, operation text, account_id uuid default null, account_email text default null,
  request_id uuid default null, account_role public.campus_role default null,
  account_name text default null, program uuid default null, identifier text default null,
  cohort integer default null, enabled boolean default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  target uuid := account_id;
  target_role public.campus_role;
begin
  if not exists (select 1 from public.profiles p where p.id=actor_id and p.active and p.role='admin') then
    raise exception 'admin_required' using errcode='42501';
  end if;
  if operation in ('find','provision') then
    select u.id into target from auth.users u where lower(u.email)=lower(account_email)
      and u.raw_app_meta_data->>'campus_request'=request_id::text
      and u.raw_app_meta_data->>'campus_actor'=actor_id::text;
    if operation='find' then return target; end if;
    if target is null or target is distinct from account_id or account_role not in ('student','lecturer') then
      raise exception 'invalid_provisioning' using errcode='23514';
    end if;
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(target::text,0));
    if exists (select 1 from public.profiles p where p.id=target) then return target; end if;
    insert into public.profiles(id,full_name,role) values(target,btrim(account_name),account_role);
    target_role := account_role;
  elsif operation in ('edit','status') then
    select p.role into target_role from public.profiles p where p.id=target for update;
    if target_role is null or target_role not in ('student','lecturer') then
      raise exception 'account_unavailable' using errcode='23514';
    end if;
    if operation='status' then
      update public.profiles p set active=enabled where p.id=target;
    else
      update public.profiles p set full_name=btrim(account_name) where p.id=target;
    end if;
  else
    raise exception 'invalid_operation' using errcode='22023';
  end if;
  if operation='provision' and target_role='student' then
    insert into public.students(id,program_id,nim,entry_year) values(target,program,identifier,cohort);
  elsif operation='provision' then
    insert into public.lecturers(id,program_id,nidn) values(target,program,identifier);
  elsif operation='edit' and target_role='student' then
    update public.students s set program_id=program,nim=identifier,entry_year=cohort where s.id=target;
  elsif operation='edit' then
    update public.lecturers l set program_id=program,nidn=identifier where l.id=target;
  end if;
  insert into public.audit_logs(actor_id,action,entity_id,details)
  values(actor_id,'account.'||operation,target,jsonb_build_object('role',target_role));
  return target;
end
$$;
revoke all on function public.manage_campus_account(uuid,text,uuid,text,uuid,public.campus_role,text,uuid,text,integer,boolean) from public, anon, authenticated;
grant execute on function public.manage_campus_account(uuid,text,uuid,text,uuid,public.campus_role,text,uuid,text,integer,boolean) to service_role;

commit;
