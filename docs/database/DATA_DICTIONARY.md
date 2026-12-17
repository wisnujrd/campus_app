# Kamus data Stage 3

Katalog diambil dari skema yang dimuat di PostgreSQL lokal. Relasi tanpa aksi penghapusan memakai perilaku FK standar PostgreSQL. Kebijakan dan transaksi dijelaskan di [rancangan database](DATABASE_FOUNDATION.md).

## campus_private.gateway_events

Ledger idempotensi webhook privat.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `event_key` | `text` | NO | — |
| `payment_id` | `uuid` | NO | — |
| `outcome` | `payment_status` | NO | — |
| `received_at` | `timestamp with time zone` | NO | `now()` |

- `CHECK ((outcome <> 'pending'::payment_status))`
- `FOREIGN KEY (payment_id) REFERENCES payments(id)`
- `PRIMARY KEY (event_key)`

## public.academic_years

Rentang tahun akademik.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `label` | `text` | NO | — |
| `starts_on` | `date` | NO | — |
| `ends_on` | `date` | NO | — |

- `CHECK ((ends_on > starts_on))`
- `UNIQUE (label)`
- `PRIMARY KEY (id)`

## public.announcements

Pengumuman admin bertarget role.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `author_id` | `uuid` | NO | — |
| `target_role` | `campus_role` | NO | — |
| `title` | `text` | NO | — |
| `body` | `text` | NO | — |
| `published_at` | `timestamp with time zone` | YES | — |
| `withdrawn_at` | `timestamp with time zone` | YES | — |

- `FOREIGN KEY (author_id) REFERENCES profiles(id)`
- `CHECK ((withdrawn_at >= published_at))`
- `PRIMARY KEY (id)`

## public.assignment_submissions

Kiriman terkini, nilai dan feedback per enrollment.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `assignment_id` | `uuid` | NO | — |
| `enrollment_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `attachment_id` | `uuid` | NO | — |
| `submitted_at` | `timestamp with time zone` | NO | `now()` |
| `score` | `numeric` | YES | — |
| `feedback` | `text` | YES | — |
| `graded_at` | `timestamp with time zone` | YES | — |

- `FOREIGN KEY (assignment_id, class_id) REFERENCES assignments(id, class_id)`
- `FOREIGN KEY (attachment_id) REFERENCES attachment_objects(id)`
- `CHECK (((score IS NULL) = (graded_at IS NULL)))`
- `FOREIGN KEY (enrollment_id, class_id) REFERENCES class_enrollments(id, class_id)`
- `PRIMARY KEY (assignment_id, enrollment_id)`
- `CHECK (((score >= (0)::numeric) AND (score <= (999999)::numeric)))`

## public.assignments

Tugas per pertemuan dan batas nilai.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `meeting_id` | `uuid` | NO | — |
| `title` | `text` | NO | — |
| `instructions` | `text` | NO | — |
| `max_score` | `numeric` | NO | — |
| `due_at` | `timestamp with time zone` | NO | — |
| `published_at` | `timestamp with time zone` | YES | — |
| `attachment_id` | `uuid` | YES | — |

- `FOREIGN KEY (attachment_id) REFERENCES attachment_objects(id)`
- `UNIQUE (id, class_id)`
- `CHECK (((max_score > (0)::numeric) AND (max_score <= (999999)::numeric)))`
- `FOREIGN KEY (meeting_id, class_id) REFERENCES class_meetings(id, class_id)`
- `PRIMARY KEY (id)`

## public.attachment_objects

Metadata file privat yang dimiliki profil.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `owner_id` | `uuid` | NO | — |
| `bucket` | `text` | NO | — |
| `object_path` | `text` | NO | — |
| `filename` | `text` | NO | — |
| `media_type` | `text` | NO | — |
| `size_bytes` | `integer` | NO | — |
| `created_at` | `timestamp with time zone` | NO | `now()` |

- `CHECK ((bucket = ANY (ARRAY['campus-avatars'::text, 'campus-materials'::text, 'campus-assignments'::text, 'campus-submissions'::text, 'campus-letter-input'::text, 'campus-issued'::text])))`
- `UNIQUE (bucket, object_path)`
- `CHECK ((btrim(object_path) <> ''::text))`
- `FOREIGN KEY (owner_id) REFERENCES profiles(id)`
- `PRIMARY KEY (id)`
- `CHECK (((size_bytes >= 1) AND (size_bytes <= 10485760)))`

## public.attendance_records

Catatan per pertemuan dan enrollment.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `session_id` | `uuid` | NO | — |
| `meeting_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `enrollment_id` | `uuid` | NO | — |
| `checked_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (enrollment_id, class_id) REFERENCES class_enrollments(id, class_id)`
- `UNIQUE (meeting_id, enrollment_id)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (session_id, meeting_id, class_id) REFERENCES attendance_sessions(id, meeting_id, class_id)`

## public.attendance_sessions

Jendela kehadiran, pengajar pembuka dan geofence.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `meeting_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `opened_by` | `uuid` | NO | — |
| `starts_at` | `timestamp with time zone` | NO | — |
| `ends_at` | `timestamp with time zone` | NO | — |
| `closed_at` | `timestamp with time zone` | YES | — |
| `latitude` | `numeric` | NO | — |
| `longitude` | `numeric` | NO | — |
| `radius_m` | `integer` | NO | — |

- `CHECK ((ends_at > starts_at))`
- `CHECK ((closed_at >= starts_at))`
- `UNIQUE (id, meeting_id, class_id)`
- `CHECK (((latitude >= ('-90'::integer)::numeric) AND (latitude <= (90)::numeric)))`
- `CHECK (((longitude >= ('-180'::integer)::numeric) AND (longitude <= (180)::numeric)))`
- `FOREIGN KEY (meeting_id, class_id) REFERENCES class_meetings(id, class_id)`
- `FOREIGN KEY (opened_by) REFERENCES lecturers(id)`
- `PRIMARY KEY (id)`
- `CHECK (((radius_m >= 1) AND (radius_m <= 10000)))`

## public.audit_logs

Log tindakan administratif dan transaksi.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `actor_id` | `uuid` | YES | — |
| `action` | `text` | NO | — |
| `entity_id` | `uuid` | YES | — |
| `details` | `jsonb` | NO | `'{}'::jsonb` |
| `created_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (actor_id) REFERENCES profiles(id)`
- `CHECK ((jsonb_typeof(details) = 'object'::text))`
- `PRIMARY KEY (id)`

## public.bills

Tagihan Rupiah per mahasiswa dan semester.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `student_id` | `uuid` | NO | — |
| `semester_id` | `uuid` | NO | — |
| `amount_rp` | `bigint` | NO | — |
| `due_on` | `date` | NO | — |
| `paid_at` | `timestamp with time zone` | YES | — |

- `CHECK ((amount_rp > 0))`
- `UNIQUE (id, amount_rp)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (semester_id) REFERENCES semesters(id)`
- `FOREIGN KEY (student_id) REFERENCES students(id)`
- `UNIQUE (student_id, semester_id)`

## public.class_announcements

Pengumuman dosen untuk kelas dan pertemuan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `meeting_id` | `uuid` | NO | — |
| `title` | `text` | NO | — |
| `body` | `text` | NO | — |
| `published_at` | `timestamp with time zone` | YES | — |

- `FOREIGN KEY (meeting_id, class_id) REFERENCES class_meetings(id, class_id)`
- `PRIMARY KEY (id)`

## public.class_enrollments

Roster kelas yang berasal dari item KRS yang disetujui.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `plan_item_id` | `uuid` | NO | — |
| `student_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `enrolled_at` | `timestamp with time zone` | NO | `now()` |

- `UNIQUE (id, class_id)`
- `PRIMARY KEY (id)`
- `UNIQUE (plan_item_id)`
- `FOREIGN KEY (plan_item_id, student_id, class_id) REFERENCES study_plan_items(id, student_id, class_id)`
- `UNIQUE (student_id, class_id)`

## public.class_lecturers

Penugasan dosen pada kelas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `class_id` | `uuid` | NO | — |
| `lecturer_id` | `uuid` | NO | — |

- `FOREIGN KEY (class_id) REFERENCES course_classes(id)`
- `FOREIGN KEY (lecturer_id) REFERENCES lecturers(id)`
- `PRIMARY KEY (class_id, lecturer_id)`

## public.class_meetings

Nomor pertemuan per kelas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `number` | `smallint` | NO | — |

- `FOREIGN KEY (class_id) REFERENCES course_classes(id)`
- `UNIQUE (class_id, number)`
- `UNIQUE (id, class_id)`
- `CHECK (((number >= 1) AND (number <= 16)))`
- `PRIMARY KEY (id)`

## public.class_schedules

Jadwal mingguan lokal kelas dan ruangan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `room_id` | `uuid` | NO | — |
| `weekday` | `smallint` | NO | — |
| `starts_at` | `time without time zone` | NO | — |
| `ends_at` | `time without time zone` | NO | — |

- `CHECK ((ends_at > starts_at))`
- `FOREIGN KEY (class_id) REFERENCES course_classes(id)`
- `UNIQUE (class_id, weekday, starts_at)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (room_id) REFERENCES rooms(id)`
- `CHECK (((weekday >= 1) AND (weekday <= 7)))`

## public.course_classes

Penawaran kelas, section, kapasitas dan kursi cadangan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `course_id` | `uuid` | NO | — |
| `semester_id` | `uuid` | NO | — |
| `section` | `text` | NO | — |
| `capacity` | `integer` | NO | — |
| `reserved_seats` | `integer` | NO | `0` |
| `required` | `boolean` | NO | `true` |

- `CHECK ((capacity > 0))`
- `CHECK (((reserved_seats >= 0) AND (reserved_seats <= capacity)))`
- `FOREIGN KEY (course_id) REFERENCES courses(id)`
- `UNIQUE (course_id, semester_id, section)`
- `UNIQUE (id, semester_id)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (semester_id) REFERENCES semesters(id)`

## public.course_prerequisites

Relasi mata kuliah dan prasyarat.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `course_id` | `uuid` | NO | — |
| `prerequisite_id` | `uuid` | NO | — |

- `CHECK ((course_id <> prerequisite_id))`
- `FOREIGN KEY (course_id) REFERENCES courses(id)`
- `PRIMARY KEY (course_id, prerequisite_id)`
- `FOREIGN KEY (prerequisite_id) REFERENCES courses(id)`

## public.courses

Katalog mata kuliah dan SKS.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `code` | `text` | NO | — |
| `name` | `text` | NO | — |
| `credits` | `smallint` | NO | — |

- `UNIQUE (code)`
- `CHECK (((credits >= 1) AND (credits <= 24)))`
- `PRIMARY KEY (id)`

## public.curricula

Kurikulum pada program studi.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `program_id` | `uuid` | NO | — |
| `name` | `text` | NO | — |

- `PRIMARY KEY (id)`
- `FOREIGN KEY (program_id) REFERENCES study_programs(id)`
- `UNIQUE (program_id, name)`

## public.curriculum_courses

Relasi kurikulum–mata kuliah.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `curriculum_id` | `uuid` | NO | — |
| `course_id` | `uuid` | NO | — |
| `required` | `boolean` | NO | `true` |

- `FOREIGN KEY (course_id) REFERENCES courses(id)`
- `FOREIGN KEY (curriculum_id) REFERENCES curricula(id)`
- `PRIMARY KEY (curriculum_id, course_id)`

## public.faculties

Katalog fakultas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `code` | `text` | NO | — |
| `name` | `text` | NO | — |

- `UNIQUE (code)`
- `PRIMARY KEY (id)`

## public.final_grades

Snapshot nilai akhir, bobot angka dan kelulusan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `enrollment_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `final_score` | `numeric` | NO | — |
| `grade_point` | `numeric` | NO | — |
| `passed` | `boolean` | NO | — |

- `FOREIGN KEY (class_id) REFERENCES grade_publications(class_id)`
- `FOREIGN KEY (enrollment_id, class_id) REFERENCES class_enrollments(id, class_id)`
- `CHECK (((final_score >= (0)::numeric) AND (final_score <= (100)::numeric)))`
- `CHECK (((grade_point >= (0)::numeric) AND (grade_point <= (4)::numeric)))`
- `PRIMARY KEY (enrollment_id)`

## public.grade_components

Komponen nilai kelas dan bobot.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `name` | `text` | NO | — |
| `weight` | `smallint` | NO | — |

- `FOREIGN KEY (class_id) REFERENCES course_classes(id)`
- `UNIQUE (class_id, name)`
- `UNIQUE (id, class_id)`
- `PRIMARY KEY (id)`
- `CHECK (((weight >= 1) AND (weight <= 100)))`

## public.grade_publications

Penanda terbit dan penguncian nilai kelas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `class_id` | `uuid` | NO | — |
| `lecturer_id` | `uuid` | NO | — |
| `published_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (class_id) REFERENCES course_classes(id)`
- `FOREIGN KEY (lecturer_id) REFERENCES lecturers(id)`
- `PRIMARY KEY (class_id)`

## public.grades

Nilai mentah per komponen dan enrollment.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `enrollment_id` | `uuid` | NO | — |
| `component_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `score` | `numeric` | NO | — |

- `FOREIGN KEY (component_id, class_id) REFERENCES grade_components(id, class_id)`
- `FOREIGN KEY (enrollment_id, class_id) REFERENCES class_enrollments(id, class_id)`
- `PRIMARY KEY (enrollment_id, component_id)`
- `CHECK (((score >= (0)::numeric) AND (score <= (100)::numeric)))`

## public.issued_letters

Artefak surat terbit dengan nomor dan snapshot identitas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `request_id` | `uuid` | NO | — |
| `issuer_id` | `uuid` | NO | — |
| `serial_number` | `text` | NO | — |
| `snapshot` | `jsonb` | NO | — |
| `attachment_id` | `uuid` | YES | — |
| `issued_at` | `timestamp with time zone` | NO | `now()` |
| `simulation` | `boolean` | NO | `true` |

- `FOREIGN KEY (attachment_id) REFERENCES attachment_objects(id)`
- `FOREIGN KEY (issuer_id) REFERENCES profiles(id)`
- `PRIMARY KEY (request_id)`
- `FOREIGN KEY (request_id) REFERENCES letter_requests(id)`
- `UNIQUE (serial_number)`
- `CHECK ((jsonb_typeof(snapshot) = 'object'::text))`

## public.learning_materials

Materi kelas, format, lampiran dan waktu publikasi.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `class_id` | `uuid` | NO | — |
| `meeting_id` | `uuid` | NO | — |
| `title` | `text` | NO | — |
| `description` | `text` | NO | — |
| `kind` | `text` | NO | — |
| `external_url` | `text` | YES | — |
| `attachment_id` | `uuid` | YES | — |
| `published_at` | `timestamp with time zone` | YES | — |

- `FOREIGN KEY (attachment_id) REFERENCES attachment_objects(id)`
- `CHECK (((kind <> ALL (ARRAY['link'::text, 'video'::text])) OR (external_url IS NOT NULL)))`
- `CHECK ((external_url ~ '^https?://[^ /]+'::text))`
- `UNIQUE (id, class_id)`
- `CHECK ((kind = ANY (ARRAY['text'::text, 'document'::text, 'link'::text, 'video'::text])))`
- `FOREIGN KEY (meeting_id, class_id) REFERENCES class_meetings(id, class_id)`
- `PRIMARY KEY (id)`

## public.learning_progress

Penanda materi dipelajari oleh enrollment.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `material_id` | `uuid` | NO | — |
| `enrollment_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |
| `completed_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (enrollment_id, class_id) REFERENCES class_enrollments(id, class_id)`
- `FOREIGN KEY (material_id, class_id) REFERENCES learning_materials(id, class_id)`
- `PRIMARY KEY (material_id, enrollment_id)`

## public.lecturers

Profil dosen dan prodi.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | — |
| `profile_role` | `campus_role` | YES | — |
| `program_id` | `uuid` | NO | — |
| `nidn` | `text` | NO | — |

- `FOREIGN KEY (id) REFERENCES profiles(id)`
- `FOREIGN KEY (id, profile_role) REFERENCES profiles(id, role)`
- `UNIQUE (nidn)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (program_id) REFERENCES study_programs(id)`

## public.letter_requests

Pengajuan dan status surat.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `student_id` | `uuid` | NO | — |
| `type_code` | `text` | NO | — |
| `purpose` | `text` | NO | — |
| `extra` | `text` | NO | — |
| `status` | `letter_status` | NO | `'draft'::letter_status` |
| `identity_snapshot` | `jsonb` | NO | `'{}'::jsonb` |
| `attachment_id` | `uuid` | YES | — |
| `created_at` | `timestamp with time zone` | NO | `now()` |
| `updated_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (attachment_id) REFERENCES attachment_objects(id)`
- `CHECK (((length(btrim(extra)) >= 1) AND (length(btrim(extra)) <= 500)))`
- `CHECK ((jsonb_typeof(identity_snapshot) = 'object'::text))`
- `PRIMARY KEY (id)`
- `CHECK (((length(btrim(purpose)) >= 1) AND (length(btrim(purpose)) <= 500)))`
- `FOREIGN KEY (student_id) REFERENCES students(id)`
- `FOREIGN KEY (type_code) REFERENCES letter_types(code)`

## public.letter_status_history

Transisi surat, catatan dan pelaku.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `request_id` | `uuid` | NO | — |
| `actor_id` | `uuid` | NO | — |
| `status` | `letter_status` | NO | — |
| `note` | `text` | NO | `''::text` |
| `changed_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (actor_id) REFERENCES profiles(id)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (request_id) REFERENCES letter_requests(id)`

## public.letter_types

Jenis surat berlabel ID/EN.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `code` | `text` | NO | — |
| `name_id` | `text` | NO | — |
| `name_en` | `text` | NO | — |
| `active` | `boolean` | NO | `true` |

- `PRIMARY KEY (code)`

## public.notifications

Inbox privat, status baca dan kunci deduplikasi.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `recipient_id` | `uuid` | NO | — |
| `category` | `text` | NO | — |
| `event_key` | `text` | NO | — |
| `entity_id` | `uuid` | YES | — |
| `payload` | `jsonb` | NO | `'{}'::jsonb` |
| `dedupe_key` | `text` | NO | — |
| `created_at` | `timestamp with time zone` | NO | `now()` |
| `read_at` | `timestamp with time zone` | YES | — |

- `CHECK ((category = ANY (ARRAY['letters'::text, 'academic'::text, 'attendance'::text, 'payment'::text, 'learning'::text])))`
- `CHECK ((jsonb_typeof(payload) = 'object'::text))`
- `PRIMARY KEY (id)`
- `UNIQUE (recipient_id, dedupe_key)`
- `FOREIGN KEY (recipient_id) REFERENCES profiles(id)`

## public.payments

Checkout, hasil pembayaran dan referensi gateway.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `bill_id` | `uuid` | NO | — |
| `amount_rp` | `bigint` | NO | — |
| `method` | `text` | NO | — |
| `status` | `payment_status` | NO | `'pending'::payment_status` |
| `checkout_key` | `uuid` | NO | — |
| `gateway_reference` | `text` | YES | — |
| `created_at` | `timestamp with time zone` | NO | `now()` |
| `expires_at` | `timestamp with time zone` | NO | — |
| `finished_at` | `timestamp with time zone` | YES | — |

- `FOREIGN KEY (bill_id, amount_rp) REFERENCES bills(id, amount_rp)`
- `CHECK ((expires_at > created_at))`
- `CHECK (((status = 'pending'::payment_status) = (finished_at IS NULL)))`
- `UNIQUE (checkout_key)`
- `UNIQUE (gateway_reference)`
- `CHECK ((method = ANY (ARRAY['va'::text, 'qris'::text])))`
- `PRIMARY KEY (id)`

## public.profiles

Identitas aplikasi, role terpercaya, dan status akses.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | — |
| `full_name` | `text` | NO | — |
| `role` | `campus_role` | NO | — |
| `active` | `boolean` | NO | `true` |
| `created_at` | `timestamp with time zone` | NO | `now()` |

- `CHECK ((btrim(full_name) <> ''::text))`
- `FOREIGN KEY (id) REFERENCES auth.users(id)`
- `UNIQUE (id, role)`
- `PRIMARY KEY (id)`

## public.rooms

Katalog ruang perkuliahan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `code` | `text` | NO | — |
| `name` | `text` | NO | — |

- `UNIQUE (code)`
- `PRIMARY KEY (id)`

## public.semesters

Rentang term dan penanda semester aktif.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `academic_year_id` | `uuid` | NO | — |
| `code` | `text` | NO | — |
| `starts_on` | `date` | NO | — |
| `ends_on` | `date` | NO | — |
| `active` | `boolean` | NO | `false` |

- `FOREIGN KEY (academic_year_id) REFERENCES academic_years(id)`
- `CHECK ((ends_on >= starts_on))`
- `UNIQUE (code)`
- `PRIMARY KEY (id)`

## public.students

Profil akademik mahasiswa, angkatan dan pembimbing.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | — |
| `profile_role` | `campus_role` | YES | — |
| `program_id` | `uuid` | NO | — |
| `nim` | `text` | NO | — |
| `entry_year` | `smallint` | NO | — |
| `advisor_id` | `uuid` | YES | — |

- `FOREIGN KEY (advisor_id) REFERENCES lecturers(id)`
- `CHECK (((entry_year >= 1900) AND (entry_year <= 2200)))`
- `FOREIGN KEY (id) REFERENCES profiles(id)`
- `FOREIGN KEY (id, profile_role) REFERENCES profiles(id, role)`
- `UNIQUE (nim)`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (program_id) REFERENCES study_programs(id)`

## public.study_plan_approvals

Riwayat keputusan admin per pengajuan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `plan_id` | `uuid` | NO | — |
| `actor_id` | `uuid` | NO | — |
| `decision` | `plan_status` | NO | — |
| `note` | `text` | NO | `''::text` |
| `decided_at` | `timestamp with time zone` | NO | `now()` |

- `FOREIGN KEY (actor_id) REFERENCES profiles(id)`
- `CHECK (((decision = 'approved'::plan_status) OR (btrim(note) <> ''::text)))`
- `CHECK ((decision = ANY (ARRAY['approved'::plan_status, 'rejected'::plan_status, 'revision_required'::plan_status])))`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (plan_id) REFERENCES study_plans(id)`

## public.study_plan_items

Pilihan kelas pada pengajuan.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `plan_id` | `uuid` | NO | — |
| `student_id` | `uuid` | NO | — |
| `semester_id` | `uuid` | NO | — |
| `class_id` | `uuid` | NO | — |

- `FOREIGN KEY (class_id, semester_id) REFERENCES course_classes(id, semester_id)`
- `UNIQUE (id, student_id, class_id)`
- `PRIMARY KEY (id)`
- `UNIQUE (plan_id, class_id)`
- `FOREIGN KEY (plan_id, student_id, semester_id) REFERENCES study_plans(id, student_id, semester_id)`

## public.study_plans

Pengajuan mahasiswa per semester dan batas SKS yang berlaku.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `student_id` | `uuid` | NO | — |
| `semester_id` | `uuid` | NO | — |
| `status` | `plan_status` | NO | `'draft'::plan_status` |
| `max_credits` | `smallint` | NO | — |
| `updated_at` | `timestamp with time zone` | NO | `now()` |

- `UNIQUE (id, student_id, semester_id)`
- `CHECK ((max_credits > 0))`
- `PRIMARY KEY (id)`
- `FOREIGN KEY (semester_id) REFERENCES semesters(id)`
- `FOREIGN KEY (student_id) REFERENCES students(id)`
- `UNIQUE (student_id, semester_id)`

## public.study_programs

Prodi dalam fakultas.

| Kolom | Tipe | NULL | Default |
|---|---|---|---|
| `id` | `uuid` | NO | `gen_random_uuid()` |
| `faculty_id` | `uuid` | NO | — |
| `code` | `text` | NO | — |
| `name` | `text` | NO | — |

- `UNIQUE (code)`
- `FOREIGN KEY (faculty_id) REFERENCES faculties(id)`
- `PRIMARY KEY (id)`

## public.academic_policies · Stage 4

Konfigurasi simulasi per semester. FK menggunakan restriksi standar. Akun aktif membaca berdasarkan RLS. Admin mengubah melalui RPC tervalidasi dan audit.

| Kolom | Tipe | NULL | Default atau constraint |
| --- | --- | --- | --- |
| semester_id | uuid | Tidak | PK, FK ke semesters.id |
| max_credits | smallint | Tidak | 9, rentang 1–36 |
| submission_opens_at | timestamptz | Ya | Awal pengajuan |
| submission_closes_at | timestamptz | Ya | Setelah atau sama dengan awal |
| changes_close_at | timestamptz | Ya | Setelah atau sama dengan akhir pengajuan |
| minimum_pass_score | numeric(5,2) | Tidak | 60, rentang 0–100 |
| a_score | numeric(5,2) | Tidak | 85, maksimum 100 |
| a_minus_score | numeric(5,2) | Tidak | 80, rentang 0 sampai a_score |

Stage 4 menambah FK langsung class_enrollments.student_id ke students.id dan class_enrollments.class_id ke course_classes.id untuk embedded query PostgREST. FK majemuk item KRS tetap berlaku.

## Stage 4C-R Completion
create_planned_class menerima meeting_date opsional di setiap elemen agendas, tanpa kolom atau tabel baru. lecturer_assignment_candidates hanya dapat dipanggil admin dan mengembalikan kandidat, status aktif, indikasi konflik, serta ringkasan jadwal mengajar semester terkait.

## Stage 4D
attachment_objects.learning_class_id dan learning_assignment_id mengikat file baru dengan kelas dan tugas pengumpulan. learning_assignment_id bersifat opsional dan FK majemuk mengikat kelas. assignments.meeting_id dan class_announcements.meeting_id opsional; class_id tetap wajib.
