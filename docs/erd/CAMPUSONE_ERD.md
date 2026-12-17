# ERD usulan KampusOne

Diagram menunjukkan relasi fisik usulan. Kolom, tipe, kunci, dan constraint lengkap tersedia di [kamus data](../database/DATA_DICTIONARY.md). Auth merupakan layanan terkelola, sedangkan attachment menunjuk objek Storage privat melalui metadata.

```mermaid
erDiagram
    SEMESTERS ||--o| ACADEMIC_POLICIES : "semester_id"
    STUDENTS ||--o{ CLASS_ENROLLMENTS : "student_id"
    COURSE_CLASSES ||--o{ CLASS_ENROLLMENTS : "class_id"
    PAYMENTS ||--o{ GATEWAY_EVENTS : "payment_id"
    PROFILES ||--o{ ANNOUNCEMENTS : "author_id"
    ASSIGNMENTS ||--o{ ASSIGNMENT_SUBMISSIONS : "assignment_id, class_id"
    ATTACHMENT_OBJECTS ||--o{ ASSIGNMENT_SUBMISSIONS : "attachment_id"
    CLASS_ENROLLMENTS ||--o{ ASSIGNMENT_SUBMISSIONS : "enrollment_id, class_id"
    ATTACHMENT_OBJECTS o|--o{ ASSIGNMENTS : "attachment_id"
    CLASS_MEETINGS ||--o{ ASSIGNMENTS : "meeting_id, class_id"
    PROFILES ||--o{ ATTACHMENT_OBJECTS : "owner_id"
    CLASS_ENROLLMENTS ||--o{ ATTENDANCE_RECORDS : "enrollment_id, class_id"
    ATTENDANCE_SESSIONS ||--o{ ATTENDANCE_RECORDS : "session_id, meeting_id, class_id"
    CLASS_MEETINGS ||--o{ ATTENDANCE_SESSIONS : "meeting_id, class_id"
    LECTURERS ||--o{ ATTENDANCE_SESSIONS : "opened_by"
    PROFILES o|--o{ AUDIT_LOGS : "actor_id"
    SEMESTERS ||--o{ BILLS : "semester_id"
    STUDENTS ||--o{ BILLS : "student_id"
    CLASS_MEETINGS ||--o{ CLASS_ANNOUNCEMENTS : "meeting_id, class_id"
    STUDY_PLAN_ITEMS ||--o{ CLASS_ENROLLMENTS : "plan_item_id, student_id, class_id"
    COURSE_CLASSES ||--o{ CLASS_LECTURERS : "class_id"
    LECTURERS ||--o{ CLASS_LECTURERS : "lecturer_id"
    COURSE_CLASSES ||--o{ CLASS_MEETINGS : "class_id"
    COURSE_CLASSES ||--o{ CLASS_SCHEDULES : "class_id"
    ROOMS ||--o{ CLASS_SCHEDULES : "room_id"
    COURSES ||--o{ COURSE_CLASSES : "course_id"
    SEMESTERS ||--o{ COURSE_CLASSES : "semester_id"
    COURSES ||--o{ COURSE_PREREQUISITES : "course_id"
    COURSES ||--o{ COURSE_PREREQUISITES : "prerequisite_id"
    STUDY_PROGRAMS ||--o{ CURRICULA : "program_id"
    COURSES ||--o{ CURRICULUM_COURSES : "course_id"
    CURRICULA ||--o{ CURRICULUM_COURSES : "curriculum_id"
    GRADE_PUBLICATIONS ||--o{ FINAL_GRADES : "class_id"
    CLASS_ENROLLMENTS ||--o{ FINAL_GRADES : "enrollment_id, class_id"
    COURSE_CLASSES ||--o{ GRADE_COMPONENTS : "class_id"
    COURSE_CLASSES ||--o| GRADE_PUBLICATIONS : "class_id"
    LECTURERS ||--o{ GRADE_PUBLICATIONS : "lecturer_id"
    GRADE_COMPONENTS ||--o{ GRADES : "component_id, class_id"
    CLASS_ENROLLMENTS ||--o{ GRADES : "enrollment_id, class_id"
    ATTACHMENT_OBJECTS o|--o{ ISSUED_LETTERS : "attachment_id"
    PROFILES ||--o{ ISSUED_LETTERS : "issuer_id"
    LETTER_REQUESTS ||--o| ISSUED_LETTERS : "request_id"
    ATTACHMENT_OBJECTS o|--o{ LEARNING_MATERIALS : "attachment_id"
    CLASS_MEETINGS ||--o{ LEARNING_MATERIALS : "meeting_id, class_id"
    CLASS_ENROLLMENTS ||--o{ LEARNING_PROGRESS : "enrollment_id, class_id"
    LEARNING_MATERIALS ||--o{ LEARNING_PROGRESS : "material_id, class_id"
    PROFILES ||--o| LECTURERS : "id"
    PROFILES o|--o{ LECTURERS : "id, profile_role"
    STUDY_PROGRAMS ||--o{ LECTURERS : "program_id"
    ATTACHMENT_OBJECTS o|--o{ LETTER_REQUESTS : "attachment_id"
    STUDENTS ||--o{ LETTER_REQUESTS : "student_id"
    LETTER_TYPES ||--o{ LETTER_REQUESTS : "type_code"
    PROFILES ||--o{ LETTER_STATUS_HISTORY : "actor_id"
    LETTER_REQUESTS ||--o{ LETTER_STATUS_HISTORY : "request_id"
    PROFILES ||--o{ NOTIFICATIONS : "recipient_id"
    BILLS ||--o{ PAYMENTS : "bill_id, amount_rp"
    AUTH_USERS ||--o| PROFILES : "id"
    ACADEMIC_YEARS ||--o{ SEMESTERS : "academic_year_id"
    LECTURERS o|--o{ STUDENTS : "advisor_id"
    PROFILES ||--o| STUDENTS : "id"
    PROFILES o|--o{ STUDENTS : "id, profile_role"
    STUDY_PROGRAMS ||--o{ STUDENTS : "program_id"
    PROFILES ||--o{ STUDY_PLAN_APPROVALS : "actor_id"
    STUDY_PLANS ||--o{ STUDY_PLAN_APPROVALS : "plan_id"
    COURSE_CLASSES ||--o{ STUDY_PLAN_ITEMS : "class_id, semester_id"
    STUDY_PLANS ||--o{ STUDY_PLAN_ITEMS : "plan_id, student_id, semester_id"
    SEMESTERS ||--o{ STUDY_PLANS : "semester_id"
    STUDENTS ||--o{ STUDY_PLANS : "student_id"
    FACULTIES ||--o{ STUDY_PROGRAMS : "faculty_id"
```

ERD fisik lama belum tersedia. Dibanding ERD konseptual, usulan mengikat profil ke Auth, menambahkan keanggotaan kurikulum, pertemuan, publikasi nilai, kiriman tugas, metadata attachment, histori surat, ledger gateway dan audit. Scope majemuk pada item KRS, enrollment, presensi, nilai dan pengumpulan menolak referensi lintas kelas atau semester. Tabel role terpisah diganti enum role pada profil server.

## Penyesuaian fisik Stage 4C
Relasi presensi tetap memakai CLASS_MEETINGS, ATTENDANCE_SESSIONS, ATTENDANCE_RECORDS dan CLASS_ENROLLMENTS. Migrasi 20261217000001 menambah ATTENDANCE_SESSIONS.max_accuracy_m. Kunci penandatangan QR tersimpan pada tabel internal campus_private.attendance_qr_key yang tidak berelasi dengan entitas akademik. Rincian publikasi dan fungsi ada di [Database Foundation](../database/DATABASE_FOUNDATION.md).

## Stage 4C-R
Satu COURSE_CLASS memiliki banyak CLASS_MEETINGS, CLASS_SCHEDULES mingguan, dan LECTURER_ASSIGNMENTS. Setiap LECTURER_ASSIGNMENT mengarah ke satu LECTURER dan memiliki banyak LECTURER_ASSIGNMENT_EVENTS. Pengajuan diterima memberi relasi pengampu di CLASS_LECTURERS. Satu CLASS_MEETING dapat memiliki beberapa ATTENDANCE_SESSIONS. ATTENDANCE_RECORDS unik pada pasangan pertemuan dan enrollment. LEARNING_MATERIALS boleh tidak memiliki pertemuan. Jika ada, FK gabungan mengikat pertemuan dengan kelas materi.

## Stage 4D
Materi, tugas dan pengumuman wajib terkait kelas dan boleh terkait pertemuan. Progres dan pengumpulan memakai enrollment. Lampiran baru membawa scope kelas dan, khusus pengumpulan, assignment. Hubungan ke nilai akademik tetap terpisah.
