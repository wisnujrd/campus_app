begin;
create table public.attachment_objects (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id),
  bucket text not null check (bucket in ('campus-avatars','campus-materials','campus-assignments','campus-submissions','campus-letter-input','campus-issued')),
  object_path text not null check (btrim(object_path) <> ''),
  filename text not null,
  media_type text not null,
  size_bytes integer not null check (size_bytes between 1 and 10485760),
  created_at timestamptz not null default now(),
  unique(bucket,object_path)
);

create table public.attendance_sessions (
  id uuid primary key default gen_random_uuid(),
  meeting_id uuid not null,
  class_id uuid not null,
  opened_by uuid not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  closed_at timestamptz check (closed_at >= starts_at),
  latitude numeric(9,6) not null check(latitude between -90 and 90),
  longitude numeric(9,6) not null check(longitude between -180 and 180),
  radius_m integer not null check(radius_m between 1 and 10000),
  foreign key(meeting_id,class_id) references public.class_meetings(id,class_id),
  foreign key(opened_by) references public.lecturers(id),
  unique(id,meeting_id,class_id)
);
create index attendance_sessions_class_time on public.attendance_sessions(class_id,starts_at desc);
create table public.attendance_records (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null,
  meeting_id uuid not null,
  class_id uuid not null,
  enrollment_id uuid not null,
  checked_at timestamptz not null default now(),
  foreign key(session_id,meeting_id,class_id) references public.attendance_sessions(id,meeting_id,class_id),
  foreign key(enrollment_id,class_id) references public.class_enrollments(id,class_id),
  unique(meeting_id,enrollment_id)
);
create index attendance_records_enrollment on public.attendance_records(enrollment_id);
create index attendance_records_by_session on public.attendance_records(session_id);

create table public.grade_components (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.course_classes(id),
  name text not null,
  weight smallint not null check(weight between 1 and 100),
  unique(class_id,name),
  unique(id,class_id)
);
create table public.grades (
  enrollment_id uuid not null,
  component_id uuid not null,
  class_id uuid not null,
  score numeric(5,2) not null check (score between 0 and 100),
  primary key(enrollment_id,component_id),
  foreign key(enrollment_id,class_id) references public.class_enrollments(id,class_id),
  foreign key(component_id,class_id) references public.grade_components(id,class_id)
);
create index grades_class_component on public.grades(class_id,component_id);
create table public.grade_publications (
  class_id uuid primary key references public.course_classes(id),
  lecturer_id uuid not null references public.lecturers(id),
  published_at timestamptz not null default now()
);
create table public.final_grades (
  enrollment_id uuid primary key,
  class_id uuid not null references public.grade_publications(class_id),
  final_score numeric(5,2) not null check(final_score between 0 and 100),
  grade_point numeric(3,2) not null check(grade_point between 0 and 4),
  passed boolean not null,
  foreign key(enrollment_id,class_id) references public.class_enrollments(id,class_id)
);
create index final_grades_by_class on public.final_grades(class_id);

create table public.learning_materials (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null,
  meeting_id uuid not null,
  title text not null,
  description text not null,
  kind text not null check (kind in ('text','document','link','video')),
  external_url text check (external_url ~ '^https?://[^ /]+'),
  attachment_id uuid references public.attachment_objects(id),
  published_at timestamptz,
  foreign key(meeting_id,class_id) references public.class_meetings(id,class_id),
  unique(id,class_id),
  check (kind not in ('link','video') or external_url is not null)
);
create index materials_class_published on public.learning_materials(class_id,published_at desc);
create table public.learning_progress (
  material_id uuid not null,
  enrollment_id uuid not null,
  class_id uuid not null,
  completed_at timestamptz not null default now(),
  primary key(material_id,enrollment_id),
  foreign key(material_id,class_id) references public.learning_materials(id,class_id),
  foreign key(enrollment_id,class_id) references public.class_enrollments(id,class_id)
);
create index learning_progress_enrollment on public.learning_progress(enrollment_id);
create table public.assignments (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null,
  meeting_id uuid not null,
  title text not null,
  instructions text not null,
  max_score numeric(8,2) not null check(max_score > 0 and max_score <= 999999),
  due_at timestamptz not null,
  published_at timestamptz,
  attachment_id uuid references public.attachment_objects(id),
  foreign key(meeting_id,class_id) references public.class_meetings(id,class_id),
  unique(id,class_id)
);
create index assignments_class_due on public.assignments(class_id,due_at);
create table public.assignment_submissions (
  assignment_id uuid not null,
  enrollment_id uuid not null,
  class_id uuid not null,
  attachment_id uuid not null references public.attachment_objects(id),
  submitted_at timestamptz not null default now(),
  score numeric(8,2) check(score between 0 and 999999),
  feedback text,
  graded_at timestamptz,
  primary key(assignment_id,enrollment_id),
  foreign key(assignment_id,class_id) references public.assignments(id,class_id),
  foreign key(enrollment_id,class_id) references public.class_enrollments(id,class_id),
  check ((score is null) = (graded_at is null))
);
create index assignment_submissions_enrollment on public.assignment_submissions(enrollment_id);
create table public.class_announcements (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null,
  meeting_id uuid not null,
  title text not null,
  body text not null,
  published_at timestamptz,
  foreign key(meeting_id,class_id) references public.class_meetings(id,class_id)
);
create index class_announcements_by_class on public.class_announcements(class_id,published_at desc);

create type public.payment_status as enum ('pending','success','failed','expired','cancelled');
create table public.bills (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id),
  semester_id uuid not null references public.semesters(id),
  amount_rp bigint not null check (amount_rp > 0),
  due_on date not null,
  paid_at timestamptz,
  unique(student_id,semester_id),
  unique(id,amount_rp)
);
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  bill_id uuid not null,
  amount_rp bigint not null,
  method text not null check(method in ('va','qris')),
  status public.payment_status not null default 'pending',
  checkout_key uuid not null unique,
  gateway_reference text unique,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null check(expires_at > created_at),
  finished_at timestamptz,
  foreign key (bill_id,amount_rp) references public.bills(id,amount_rp),
  check ((status = 'pending') = (finished_at is null))
);
create unique index payments_one_live_or_paid on public.payments(bill_id) where status in ('pending','success');
create index payments_bill_history on public.payments(bill_id,created_at desc);
create table campus_private.gateway_events (
  event_key text primary key,
  payment_id uuid not null references public.payments(id),
  outcome public.payment_status not null check (outcome <> 'pending'),
  received_at timestamptz not null default now()
);

create type public.letter_status as enum ('draft','submitted','review','revision','approved','rejected','issued','cancelled');
create table public.letter_types (
  code text primary key,
  name_id text not null,
  name_en text not null,
  active boolean not null default true
);
create table public.letter_requests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id),
  type_code text not null references public.letter_types(code),
  purpose text not null check (length(btrim(purpose)) between 1 and 500),
  extra text not null check (length(btrim(extra)) between 1 and 500),
  status public.letter_status not null default 'draft',
  identity_snapshot jsonb not null default '{}' check (jsonb_typeof(identity_snapshot) = 'object'),
  attachment_id uuid references public.attachment_objects(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index letter_requests_inbox on public.letter_requests(student_id,created_at desc);
create index letter_requests_queue on public.letter_requests(status,created_at);
create table public.letter_status_history (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.letter_requests(id),
  actor_id uuid not null references public.profiles(id),
  status public.letter_status not null,
  note text not null default '',
  changed_at timestamptz not null default now()
);
create index letter_history_request on public.letter_status_history(request_id,changed_at);
create table public.issued_letters (
  request_id uuid primary key references public.letter_requests(id),
  issuer_id uuid not null references public.profiles(id),
  serial_number text not null unique,
  snapshot jsonb not null check (jsonb_typeof(snapshot) = 'object'),
  attachment_id uuid references public.attachment_objects(id),
  issued_at timestamptz not null default now(),
  simulation boolean not null default true
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id),
  category text not null check(category in ('letters','academic','attendance','payment','learning')),
  event_key text not null,
  entity_id uuid,
  payload jsonb not null default '{}' check(jsonb_typeof(payload) = 'object'),
  dedupe_key text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique(recipient_id,dedupe_key)
);
create index notifications_inbox on public.notifications(recipient_id,created_at desc);
create index notifications_unread on public.notifications(recipient_id) where read_at is null;
create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id),
  target_role public.campus_role not null,
  title text not null,
  body text not null,
  published_at timestamptz,
  withdrawn_at timestamptz check(withdrawn_at >= published_at)
);
create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  action text not null,
  entity_id uuid,
  details jsonb not null default '{}' check(jsonb_typeof(details) = 'object'),
  created_at timestamptz not null default now()
);
create index audit_logs_entity on public.audit_logs(entity_id,created_at desc);
commit;
