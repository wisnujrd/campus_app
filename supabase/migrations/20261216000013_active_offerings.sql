begin;

-- An active student needs to read the active term's catalog before a draft
-- exists. Roster and individual enrollment remain governed by their own RLS.
create or replace function campus_private.offering_visible(target_class uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select campus_private.teaches(target_class) or campus_private.enrolled(target_class) or (
    (select campus_private.actor_role())='student' and exists (
      select 1 from public.course_classes c join public.semesters s on s.id=c.semester_id
      where c.id=target_class and (s.active or exists (
        select 1 from public.study_plans p
        where p.semester_id=c.semester_id and p.student_id=(select campus_private.actor())
          and p.status in ('draft','revision_required','submitted')
      ))
    )
  )
$$;

commit;
