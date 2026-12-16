begin;
grant usage on schema campus_private to authenticated, service_role;
create function campus_private.actor() returns uuid
language sql stable security definer set search_path = ''
as $$
  select p.id from public.profiles p where p.id=(select auth.uid()) and p.active;
$$;
revoke all on function campus_private.actor() from public, anon, authenticated;
grant execute on function campus_private.actor() to authenticated;

create function campus_private.actor_role() returns public.campus_role
language sql stable security definer set search_path = ''
as $$
  select p.role from public.profiles p where p.id=(select auth.uid()) and p.active;
$$;
revoke all on function campus_private.actor_role() from public, anon, authenticated;
grant execute on function campus_private.actor_role() to authenticated;

create function campus_private.is_admin() returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((select campus_private.actor_role())='admin',false);
$$;
revoke all on function campus_private.is_admin() from public, anon, authenticated;
grant execute on function campus_private.is_admin() to authenticated;

create function campus_private.teaches(target_class uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select campus_private.actor_role())='lecturer' and exists (
    select 1 from public.class_lecturers cl where cl.class_id=target_class and cl.lecturer_id=(select campus_private.actor())
  );
$$;
revoke all on function campus_private.teaches(uuid) from public, anon, authenticated;
grant execute on function campus_private.teaches(uuid) to authenticated;

create function campus_private.enrolled(target_class uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select campus_private.actor_role())='student' and exists (
    select 1 from public.class_enrollments e where e.class_id=target_class and e.student_id=(select campus_private.actor())
  );
$$;
revoke all on function campus_private.enrolled(uuid) from public, anon, authenticated;
grant execute on function campus_private.enrolled(uuid) to authenticated;

create function campus_private.owns_enrollment(target_enrollment uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select campus_private.actor_role())='student' and exists (
    select 1 from public.class_enrollments e where e.id=target_enrollment and e.student_id=(select campus_private.actor())
  );
$$;
revoke all on function campus_private.owns_enrollment(uuid) from public, anon, authenticated;
grant execute on function campus_private.owns_enrollment(uuid) to authenticated;

create function campus_private.offering_visible(target_class uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select campus_private.teaches(target_class) or campus_private.enrolled(target_class) or (
    (select campus_private.actor_role())='student' and exists (
      select 1 from public.course_classes c join public.study_plans p on p.semester_id=c.semester_id
      where c.id=target_class and p.student_id=(select campus_private.actor()) and p.status in ('draft','revision_required','submitted')
    )
  );
$$;
revoke all on function campus_private.offering_visible(uuid) from public, anon, authenticated;
grant execute on function campus_private.offering_visible(uuid) to authenticated;

create function campus_private.has_student_in_roster(target_student uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select (select campus_private.actor_role())='lecturer' and exists (
    select 1 from public.class_enrollments e
    join public.class_lecturers l on l.class_id=e.class_id
    where e.student_id=target_student and l.lecturer_id=(select campus_private.actor())
  );
$$;
revoke all on function campus_private.has_student_in_roster(uuid) from public, anon, authenticated;
grant execute on function campus_private.has_student_in_roster(uuid) to authenticated;

create function campus_private.has_visible_lecturer(target_lecturer uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.class_lecturers l where l.lecturer_id=target_lecturer and campus_private.offering_visible(l.class_id)
  );
$$;
revoke all on function campus_private.has_visible_lecturer(uuid) from public, anon, authenticated;
grant execute on function campus_private.has_visible_lecturer(uuid) to authenticated;

create function campus_private.can_read_profile(target_profile uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select campus_private.has_student_in_roster(target_profile) or campus_private.has_visible_lecturer(target_profile);
$$;
revoke all on function campus_private.can_read_profile(uuid) from public, anon, authenticated;
grant execute on function campus_private.can_read_profile(uuid) to authenticated;

alter table public.profiles enable row level security;
revoke all on public.profiles from public, anon, authenticated;
grant select,insert,update,delete on public.profiles to service_role;
grant select on public.profiles to authenticated;
create policy profiles_read on public.profiles for select to authenticated
using (id = (select campus_private.actor()) or (select campus_private.is_admin()) or campus_private.can_read_profile(id));

alter table public.students enable row level security;
revoke all on public.students from public, anon, authenticated;
grant select,insert,update,delete on public.students to service_role;
grant select on public.students to authenticated;
create policy students_read on public.students for select to authenticated
using (id = (select campus_private.actor()) or (select campus_private.is_admin()) or campus_private.has_student_in_roster(id));

alter table public.lecturers enable row level security;
revoke all on public.lecturers from public, anon, authenticated;
grant select,insert,update,delete on public.lecturers to service_role;
grant select on public.lecturers to authenticated;
create policy lecturers_read on public.lecturers for select to authenticated
using (id = (select campus_private.actor()) or (select campus_private.is_admin()) or campus_private.has_visible_lecturer(id));

alter table public.faculties enable row level security;
revoke all on public.faculties from public, anon, authenticated;
grant select,insert,update,delete on public.faculties to service_role;
grant select on public.faculties to authenticated;
create policy faculties_read on public.faculties for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.study_programs enable row level security;
revoke all on public.study_programs from public, anon, authenticated;
grant select,insert,update,delete on public.study_programs to service_role;
grant select on public.study_programs to authenticated;
create policy study_programs_read on public.study_programs for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.academic_years enable row level security;
revoke all on public.academic_years from public, anon, authenticated;
grant select,insert,update,delete on public.academic_years to service_role;
grant select on public.academic_years to authenticated;
create policy academic_years_read on public.academic_years for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.semesters enable row level security;
revoke all on public.semesters from public, anon, authenticated;
grant select,insert,update,delete on public.semesters to service_role;
grant select on public.semesters to authenticated;
create policy semesters_read on public.semesters for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.rooms enable row level security;
revoke all on public.rooms from public, anon, authenticated;
grant select,insert,update,delete on public.rooms to service_role;
grant select on public.rooms to authenticated;
create policy rooms_read on public.rooms for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.courses enable row level security;
revoke all on public.courses from public, anon, authenticated;
grant select,insert,update,delete on public.courses to service_role;
grant select on public.courses to authenticated;
create policy courses_read on public.courses for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.curricula enable row level security;
revoke all on public.curricula from public, anon, authenticated;
grant select,insert,update,delete on public.curricula to service_role;
grant select on public.curricula to authenticated;
create policy curricula_read on public.curricula for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.curriculum_courses enable row level security;
revoke all on public.curriculum_courses from public, anon, authenticated;
grant select,insert,update,delete on public.curriculum_courses to service_role;
grant select on public.curriculum_courses to authenticated;
create policy curriculum_courses_read on public.curriculum_courses for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.course_prerequisites enable row level security;
revoke all on public.course_prerequisites from public, anon, authenticated;
grant select,insert,update,delete on public.course_prerequisites to service_role;
grant select on public.course_prerequisites to authenticated;
create policy course_prerequisites_read on public.course_prerequisites for select to authenticated
using ((select campus_private.actor()) is not null);

alter table public.course_classes enable row level security;
revoke all on public.course_classes from public, anon, authenticated;
grant select,insert,update,delete on public.course_classes to service_role;
grant select on public.course_classes to authenticated;
create policy course_classes_read on public.course_classes for select to authenticated
using ((select campus_private.is_admin()) or campus_private.offering_visible(id));

alter table public.class_schedules enable row level security;
revoke all on public.class_schedules from public, anon, authenticated;
grant select,insert,update,delete on public.class_schedules to service_role;
grant select on public.class_schedules to authenticated;
create policy class_schedules_read on public.class_schedules for select to authenticated
using ((select campus_private.is_admin()) or campus_private.offering_visible(class_id));

alter table public.class_lecturers enable row level security;
revoke all on public.class_lecturers from public, anon, authenticated;
grant select,insert,update,delete on public.class_lecturers to service_role;
grant select on public.class_lecturers to authenticated;
create policy class_lecturers_read on public.class_lecturers for select to authenticated
using ((select campus_private.is_admin()) or campus_private.offering_visible(class_id));

alter table public.class_meetings enable row level security;
revoke all on public.class_meetings from public, anon, authenticated;
grant select,insert,update,delete on public.class_meetings to service_role;
grant select on public.class_meetings to authenticated;
create policy class_meetings_read on public.class_meetings for select to authenticated
using ((select campus_private.is_admin()) or campus_private.teaches(class_id) or campus_private.enrolled(class_id));

alter table public.study_plans enable row level security;
revoke all on public.study_plans from public, anon, authenticated;
grant select,insert,update,delete on public.study_plans to service_role;
grant select on public.study_plans to authenticated;
create policy study_plans_read on public.study_plans for select to authenticated
using ((select campus_private.is_admin()) or student_id = (select campus_private.actor()));

alter table public.study_plan_items enable row level security;
revoke all on public.study_plan_items from public, anon, authenticated;
grant select,insert,update,delete on public.study_plan_items to service_role;
grant select on public.study_plan_items to authenticated;
create policy study_plan_items_read on public.study_plan_items for select to authenticated
using ((select campus_private.is_admin()) or student_id = (select campus_private.actor()));

alter table public.study_plan_approvals enable row level security;
revoke all on public.study_plan_approvals from public, anon, authenticated;
grant select,insert,update,delete on public.study_plan_approvals to service_role;
grant select on public.study_plan_approvals to authenticated;
create policy study_plan_approvals_read on public.study_plan_approvals for select to authenticated
using ((select campus_private.is_admin()) or exists (select 1 from public.study_plans p where p.id=plan_id and p.student_id=(select campus_private.actor())));

alter table public.class_enrollments enable row level security;
revoke all on public.class_enrollments from public, anon, authenticated;
grant select,insert,update,delete on public.class_enrollments to service_role;
grant select on public.class_enrollments to authenticated;
create policy class_enrollments_read on public.class_enrollments for select to authenticated
using ((select campus_private.is_admin()) or student_id = (select campus_private.actor()) or campus_private.teaches(class_id));

alter table public.attendance_sessions enable row level security;
revoke all on public.attendance_sessions from public, anon, authenticated;
grant select,insert,update,delete on public.attendance_sessions to service_role;
grant select on public.attendance_sessions to authenticated;
create policy attendance_sessions_read on public.attendance_sessions for select to authenticated
using ((select campus_private.is_admin()) or campus_private.teaches(class_id) or campus_private.enrolled(class_id));

alter table public.attendance_records enable row level security;
revoke all on public.attendance_records from public, anon, authenticated;
grant select,insert,update,delete on public.attendance_records to service_role;
grant select on public.attendance_records to authenticated;
create policy attendance_records_read on public.attendance_records for select to authenticated
using ((select campus_private.is_admin()) or campus_private.teaches(class_id) or campus_private.owns_enrollment(enrollment_id));

alter table public.grade_components enable row level security;
revoke all on public.grade_components from public, anon, authenticated;
grant select,insert,update,delete on public.grade_components to service_role;
grant select on public.grade_components to authenticated;
create policy grade_components_read on public.grade_components for select to authenticated
using (campus_private.teaches(class_id) or (campus_private.enrolled(class_id) and exists (select 1 from public.grade_publications p where p.class_id=grade_components.class_id)));

alter table public.grades enable row level security;
revoke all on public.grades from public, anon, authenticated;
grant select,insert,update,delete on public.grades to service_role;
grant select on public.grades to authenticated;
create policy grades_read on public.grades for select to authenticated
using (campus_private.teaches(class_id) or (campus_private.owns_enrollment(enrollment_id) and exists (select 1 from public.grade_publications p where p.class_id=grades.class_id)));

alter table public.grade_publications enable row level security;
revoke all on public.grade_publications from public, anon, authenticated;
grant select,insert,update,delete on public.grade_publications to service_role;
grant select on public.grade_publications to authenticated;
create policy grade_publications_read on public.grade_publications for select to authenticated
using ((select campus_private.is_admin()) or campus_private.teaches(class_id) or campus_private.enrolled(class_id));

alter table public.final_grades enable row level security;
revoke all on public.final_grades from public, anon, authenticated;
grant select,insert,update,delete on public.final_grades to service_role;
grant select on public.final_grades to authenticated;
create policy final_grades_read on public.final_grades for select to authenticated
using ((select campus_private.is_admin()) or campus_private.teaches(class_id) or campus_private.owns_enrollment(enrollment_id));

alter table public.learning_materials enable row level security;
revoke all on public.learning_materials from public, anon, authenticated;
grant select,insert,update,delete on public.learning_materials to service_role;
grant select on public.learning_materials to authenticated;
create policy learning_materials_read on public.learning_materials for select to authenticated
using (campus_private.teaches(class_id) or (published_at <= now() and campus_private.enrolled(class_id)));

alter table public.learning_progress enable row level security;
revoke all on public.learning_progress from public, anon, authenticated;
grant select,insert,update,delete on public.learning_progress to service_role;
grant select on public.learning_progress to authenticated;
create policy learning_progress_read on public.learning_progress for select to authenticated
using (campus_private.teaches(class_id) or campus_private.owns_enrollment(enrollment_id));

alter table public.assignments enable row level security;
revoke all on public.assignments from public, anon, authenticated;
grant select,insert,update,delete on public.assignments to service_role;
grant select on public.assignments to authenticated;
create policy assignments_read on public.assignments for select to authenticated
using (campus_private.teaches(class_id) or (published_at <= now() and campus_private.enrolled(class_id)));

alter table public.assignment_submissions enable row level security;
revoke all on public.assignment_submissions from public, anon, authenticated;
grant select,insert,update,delete on public.assignment_submissions to service_role;
grant select on public.assignment_submissions to authenticated;
create policy assignment_submissions_read on public.assignment_submissions for select to authenticated
using (campus_private.teaches(class_id) or campus_private.owns_enrollment(enrollment_id));

alter table public.class_announcements enable row level security;
revoke all on public.class_announcements from public, anon, authenticated;
grant select,insert,update,delete on public.class_announcements to service_role;
grant select on public.class_announcements to authenticated;
create policy class_announcements_read on public.class_announcements for select to authenticated
using (campus_private.teaches(class_id) or (published_at <= now() and campus_private.enrolled(class_id)));

alter table public.bills enable row level security;
revoke all on public.bills from public, anon, authenticated;
grant select,insert,update,delete on public.bills to service_role;
grant select on public.bills to authenticated;
create policy bills_read on public.bills for select to authenticated
using ((select campus_private.is_admin()) or student_id = (select campus_private.actor()));

alter table public.payments enable row level security;
revoke all on public.payments from public, anon, authenticated;
grant select,insert,update,delete on public.payments to service_role;
grant select on public.payments to authenticated;
create policy payments_read on public.payments for select to authenticated
using ((select campus_private.is_admin()) or exists (select 1 from public.bills b where b.id=bill_id and b.student_id=(select campus_private.actor())));

alter table public.letter_types enable row level security;
revoke all on public.letter_types from public, anon, authenticated;
grant select,insert,update,delete on public.letter_types to service_role;
grant select on public.letter_types to authenticated;
create policy letter_types_read on public.letter_types for select to authenticated
using ((select campus_private.is_admin()) or (active and (select campus_private.actor_role())='student'));

alter table public.letter_requests enable row level security;
revoke all on public.letter_requests from public, anon, authenticated;
grant select,insert,update,delete on public.letter_requests to service_role;
grant select on public.letter_requests to authenticated;
create policy letter_requests_read on public.letter_requests for select to authenticated
using ((select campus_private.is_admin()) or student_id = (select campus_private.actor()));

alter table public.letter_status_history enable row level security;
revoke all on public.letter_status_history from public, anon, authenticated;
grant select,insert,update,delete on public.letter_status_history to service_role;
grant select on public.letter_status_history to authenticated;
create policy letter_status_history_read on public.letter_status_history for select to authenticated
using (exists (select 1 from public.letter_requests r where r.id=request_id));

alter table public.issued_letters enable row level security;
revoke all on public.issued_letters from public, anon, authenticated;
grant select,insert,update,delete on public.issued_letters to service_role;
grant select on public.issued_letters to authenticated;
create policy issued_letters_read on public.issued_letters for select to authenticated
using (exists (select 1 from public.letter_requests r where r.id=request_id and r.status='issued'));

alter table public.notifications enable row level security;
revoke all on public.notifications from public, anon, authenticated;
grant select,insert,update,delete on public.notifications to service_role;
grant select on public.notifications to authenticated;
create policy notifications_read on public.notifications for select to authenticated
using (recipient_id = (select campus_private.actor()));

alter table public.announcements enable row level security;
revoke all on public.announcements from public, anon, authenticated;
grant select,insert,update,delete on public.announcements to service_role;
grant select on public.announcements to authenticated;
create policy announcements_read on public.announcements for select to authenticated
using ((select campus_private.is_admin()) or (target_role = (select campus_private.actor_role()) and published_at <= now() and withdrawn_at is null));

alter table public.audit_logs enable row level security;
revoke all on public.audit_logs from public, anon, authenticated;
grant select,insert,update,delete on public.audit_logs to service_role;
grant select on public.audit_logs to authenticated;
create policy audit_logs_read on public.audit_logs for select to authenticated
using ((select campus_private.is_admin()));

alter table public.attachment_objects enable row level security;
revoke all on public.attachment_objects from public, anon, authenticated;
grant select,insert,update,delete on public.attachment_objects to service_role;
alter table campus_private.gateway_events enable row level security;
revoke all on campus_private.gateway_events from public, anon, authenticated, service_role;
commit;
