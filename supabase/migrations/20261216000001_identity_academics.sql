begin;
create schema campus_private;
revoke all on schema campus_private from public, anon, authenticated;

create type public.campus_role as enum ('student','lecturer','admin');
create type public.plan_status as enum ('draft','submitted','revision_required','approved','rejected');

create table public.profiles (
  id uuid primary key references auth.users(id),
  full_name text not null check (btrim(full_name) <> ''),
  role public.campus_role not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, role)
);

create table public.faculties (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null
);
create table public.study_programs (
  id uuid primary key default gen_random_uuid(),
  faculty_id uuid not null references public.faculties(id),
  code text not null unique,
  name text not null
);
create table public.students (
  id uuid primary key references public.profiles(id),
  profile_role public.campus_role generated always as ('student'::public.campus_role) stored,
  program_id uuid not null references public.study_programs(id),
  nim text not null unique,
  entry_year smallint not null check (entry_year between 1900 and 2200),
  foreign key (id,profile_role) references public.profiles(id,role)
);
create table public.lecturers (
  id uuid primary key references public.profiles(id),
  profile_role public.campus_role generated always as ('lecturer'::public.campus_role) stored,
  program_id uuid not null references public.study_programs(id),
  nidn text not null unique,
  foreign key (id,profile_role) references public.profiles(id,role)
);
alter table public.students add column advisor_id uuid references public.lecturers(id);

create table public.academic_years (
  id uuid primary key default gen_random_uuid(),
  label text not null unique,
  starts_on date not null,
  ends_on date not null check (ends_on > starts_on)
);
create table public.semesters (
  id uuid primary key default gen_random_uuid(),
  academic_year_id uuid not null references public.academic_years(id),
  code text not null unique,
  starts_on date not null,
  ends_on date not null check (ends_on >= starts_on),
  active boolean not null default false
);
create unique index semesters_single_active on public.semesters(active) where active;
create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null
);
create table public.courses (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  credits smallint not null check (credits between 1 and 24)
);
create table public.curricula (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.study_programs(id),
  name text not null,
  unique(program_id,name)
);
create table public.curriculum_courses (
  curriculum_id uuid not null references public.curricula(id),
  course_id uuid not null references public.courses(id),
  required boolean not null default true,
  primary key(curriculum_id,course_id)
);
create table public.course_prerequisites (
  course_id uuid not null references public.courses(id),
  prerequisite_id uuid not null references public.courses(id),
  primary key(course_id,prerequisite_id),
  check (course_id <> prerequisite_id)
);
create table public.course_classes (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id),
  semester_id uuid not null references public.semesters(id),
  section text not null,
  capacity integer not null check (capacity > 0),
  reserved_seats integer not null default 0 check (reserved_seats between 0 and capacity),
  required boolean not null default true,
  unique (course_id,semester_id,section),
  unique (id,semester_id)
);
create index course_classes_semester on public.course_classes(semester_id);
create table public.class_schedules (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.course_classes(id),
  room_id uuid not null references public.rooms(id),
  weekday smallint not null check (weekday between 1 and 7),
  starts_at time not null,
  ends_at time not null check (ends_at > starts_at),
  unique(class_id,weekday,starts_at)
);
create index class_schedules_room_time on public.class_schedules(room_id,weekday,starts_at);
create table public.class_lecturers (
  class_id uuid not null references public.course_classes(id),
  lecturer_id uuid not null references public.lecturers(id),
  primary key(class_id,lecturer_id)
);
create index class_lecturers_by_lecturer on public.class_lecturers(lecturer_id,class_id);
create table public.class_meetings (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.course_classes(id),
  number smallint not null check (number between 1 and 16),
  unique (class_id,number),
  unique (id,class_id)
);

create table public.study_plans (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id),
  semester_id uuid not null references public.semesters(id),
  status public.plan_status not null default 'draft',
  max_credits smallint not null check (max_credits > 0),
  updated_at timestamptz not null default now(),
  unique(student_id,semester_id),
  unique(id,student_id,semester_id)
);
create index study_plans_queue on public.study_plans(semester_id,status);
create table public.study_plan_items (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null,
  student_id uuid not null,
  semester_id uuid not null,
  class_id uuid not null,
  foreign key(plan_id,student_id,semester_id) references public.study_plans(id,student_id,semester_id),
  foreign key(class_id,semester_id) references public.course_classes(id,semester_id),
  unique(plan_id,class_id),
  unique(id,student_id,class_id)
);
create index study_plan_items_by_class on public.study_plan_items(class_id);
create table public.study_plan_approvals (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.study_plans(id),
  actor_id uuid not null references public.profiles(id),
  decision public.plan_status not null check (decision in ('approved','rejected','revision_required')),
  note text not null default '',
  decided_at timestamptz not null default now(),
  check (decision = 'approved' or btrim(note) <> '')
);
create index study_plan_approvals_by_plan on public.study_plan_approvals(plan_id,decided_at);
create table public.class_enrollments (
  id uuid primary key default gen_random_uuid(),
  plan_item_id uuid not null unique,
  student_id uuid not null,
  class_id uuid not null,
  enrolled_at timestamptz not null default now(),
  foreign key(plan_item_id,student_id,class_id) references public.study_plan_items(id,student_id,class_id),
  unique(student_id,class_id),
  unique(id,class_id)
);
create index class_enrollments_roster on public.class_enrollments(class_id,student_id);
commit;
