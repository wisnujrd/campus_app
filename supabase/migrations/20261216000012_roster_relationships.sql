begin;

-- Explicit foreign keys expose existing implied relationships to PostgREST,
-- while table policies still restrict each side of an embedded read.
alter table public.class_enrollments
  add constraint class_enrollments_student_id_fkey foreign key(student_id) references public.students(id),
  add constraint class_enrollments_class_id_fkey foreign key(class_id) references public.course_classes(id);

commit;
