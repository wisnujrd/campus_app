begin;

create function campus_private.remove_unused_class_components() returns trigger
language plpgsql set search_path = '' as $$
begin
  if not exists (select 1 from public.class_enrollments e where e.class_id=old.id)
    and not exists (select 1 from public.grade_publications p where p.class_id=old.id) then
    delete from public.grade_components where class_id=old.id;
  end if;
  return old;
end
$$;
revoke all on function campus_private.remove_unused_class_components() from public, anon, authenticated;
create trigger remove_unused_class_components before delete on public.course_classes
for each row execute function campus_private.remove_unused_class_components();

commit;
