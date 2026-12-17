import 'package:flutter/foundation.dart';
import '../../features/attendance/services/attendance_services.dart';
import '../../features/attendance/models/attendance.dart';
import '../../features/academic/models/planned_meeting.dart';
import '../../features/finance/models/payment.dart';
import '../../features/elearning/models/learning.dart';
import '../../features/administration/models/letter.dart';
import '../../features/notifications/models/campus_notice.dart';
import '../../features/admin/models/admin_models.dart';
import '../models/entities.dart';
import '../models/user_role.dart';

/// Single in-memory source for all demo data. Resets when the app restarts.
class MockDatabase {
  final attendanceRevision = ValueNotifier<int>(0);
  final attendanceQr = DemoQr();
  MockDatabase({DateTime? now}) : now = now ?? DateTime(2026, 12, 14, 8, 30) {
    _seed();
    for (final room in schedules.map((s) => s.roomCode).toSet()) {
      masterEntries.add((
        kind: MasterKind.room,
        id: room,
        name: room,
        parent: null,
      ));
    }
  }

  /// Fixed demo clock so schedules and due dates stay predictable.
  final DateTime now;
  static const activeSemesterId = 'sm-5';
  String currentSemesterId = activeSemesterId;
  static const requiredCredits = 144;
  static const studyProgramName = 'Teknik Informatika';
  static const demoPassword = 'demo123';

  static const accounts = {
    UserRole.student: 'budi.santoso@kampus.ac.id',
    UserRole.lecturer: 'andi.wijaya@kampus.ac.id',
    UserRole.admin: 'admin@kampus.ac.id',
  };

  final profiles = <Profile>[
    Profile('pr-student', 'Budi Santoso', 'budi.santoso@kampus.ac.id'),
    Profile(
      'pr-lecturer',
      'Dr. Andi Wijaya, M.Kom.',
      'andi.wijaya@kampus.ac.id',
    ),
    Profile(
      'pr-lecturer2',
      'Prof. Siti Rahma, Ph.D.',
      'lecturer2@example.invalid',
    ),
    Profile('pr-admin', 'Admin Akademik', 'admin@kampus.ac.id'),
  ];
  final userRoles = {
    'pr-student': UserRole.student,
    'pr-lecturer': UserRole.lecturer,
    'pr-admin': UserRole.admin,
    'pr-lecturer2': UserRole.lecturer,
  };
  final students = <Student>[
    Student('st-1', 'pr-student', 'sp-if', 'lc-1', '2206012345', 2024),
  ];
  final lecturers = [
    Lecturer('lc-2', 'pr-lecturer2', 'sp-if', '0312048902'),
    Lecturer('lc-1', 'pr-lecturer', 'sp-if', '0312048901'),
  ];

  final meetings = <String, ClassMeeting>{};
  final plannedMeetings = <PlannedMeeting>[];
  final teachingAssignments = <Map<String, dynamic>>[];
  final attendanceSessions = <AttendanceSession>[];
  final attendanceRecords = <AttendanceRecord>[];
  final courses = <Course>[];
  final classes = <CourseClass>[];
  final schedules = <ClassSchedule>[];
  final studyPlans = <StudyPlan>[];
  final studyPlanItems = <StudyPlanItem>[];
  final enrollments = <ClassEnrollment>[];
  final finalGrades = <FinalGrade>[];
  final gradeComponents = <GradeComponent>[];
  final grades = <Grade>[];
  final classLecturers = <({String classId, String lecturerId})>[];
  final letters = <LetterRequest>[];
  final notices = <CampusNotice>[];
  final noticeRevision = ValueNotifier<int>(0);

  String? enrollmentProfile(String enrollmentId) {
    final enrollment = enrollments
        .where((e) => e.id == enrollmentId)
        .firstOrNull;
    final item = studyPlanItems
        .where((i) => i.id == enrollment?.studyPlanItemId)
        .firstOrNull;
    final plan = studyPlans.where((p) => p.id == item?.studyPlanId).firstOrNull;
    return students
        .where((s) => s.id == plan?.studentId)
        .firstOrNull
        ?.profileId;
  }

  Iterable<String> classRecipients(String classId) => roster(
    classId,
  ).map((e) => enrollmentProfile(e.id)).whereType<String>().toSet();

  void notify(
    String? recipient,
    NoticeKind kind,
    NoticeEvent event,
    String reference,
    String route,
    String detail,
    DateTime time, {
    String version = '',
  }) {
    if (recipient == null) return;
    final id = '${event.name}:$reference:$version:$recipient';
    if (notices.any((n) => n.id == id)) return;
    notices.add(
      CampusNotice(id, recipient, kind, event, reference, route, time, detail),
    );
    noticeRevision.value++;
  }

  final inactiveProfiles = <String>{};
  final adminCreatedProfiles = <String>{};
  final adminAudit = <AuditEntry>[];
  final curriculumCourses = <({String curriculum, String course})>{};
  final adminAnnouncements = <AdminAnnouncement>[];
  final masterEntries = <MasterEntry>[
    (
      kind: MasterKind.faculty,
      id: 'fac-demo',
      name: 'Fakultas Teknologi (Demo)',
      parent: null,
    ),
    (
      kind: MasterKind.program,
      id: 'sp-if',
      name: studyProgramName,
      parent: 'fac-demo',
    ),
    (
      kind: MasterKind.year,
      id: 'year-demo',
      name: '2026/2027 (Demo)',
      parent: null,
    ),
    for (var n = 1; n <= 6; n++)
      (
        kind: MasterKind.semester,
        id: 'sm-$n',
        name: 'Semester $n',
        parent: 'year-demo',
      ),
  ];
  String? programNameOf(String id) => masterEntries
      .where((m) => m.kind == MasterKind.program && m.id == id)
      .firstOrNull
      ?.name;
  int adminSequence = 0;
  final learningRevision = ValueNotifier<int>(0);
  final learningItems = <LearningItem>[
    LearningItem(
      id: 'material-1',
      classId: 'cl-if501',
      kind: LearningKind.material,
      meeting: 7,
      title: 'Pertemuan 7: State Management Flutter',
      body: 'Riverpod · ProviderScope · AsyncNotifier',
      updated: DateTime(2026, 12, 14),
      format: MaterialKind.document,
      attachment: (name: 'State Management Flutter.pdf', size: 2048),
    ),
  ];
  final learningProgress = <({String item, String enrollment})>{};
  final submissions = <Submission>[];
  int learningSequence = 1;
  final payments = <Payment>[];
  final bills = <Bill>[
    Bill(
      'bl-5',
      'st-1',
      activeSemesterId,
      5500000,
      DateTime(2026, 12, 20),
      'unpaid',
    ),
  ];

  static const krsSemesterId = 'sm-6';

  /// Demo limit, not a campus rule.
  static const maxCredits = 9;
  final classInfo =
      <
        String,
        ({
          int capacity,
          int reservedSeats,
          bool isRequired,
          String? prerequisite,
          String lecturer,
        })
      >{};

  /// Classmates of the demo student in IF501, plus its grade setup.
  void _roster() {
    const names = [
      'Siti Aminah',
      'Rizky Pratama',
      'Dewi Lestari',
      'Agus Setiawan',
      'Maya Putri',
    ];
    for (var i = 0; i < names.length; i++) {
      final n = i + 2;
      profiles.add(Profile('pr-st$n', names[i], 'mahasiswa$n@kampus.ac.id'));
      students.add(
        Student('st-$n', 'pr-st$n', 'sp-if', 'lc-1', '22060123${46 + i}', 2024),
      );
      studyPlans.add(StudyPlan('pl-r$n', 'st-$n', 'sm-5', 'approved'));
      studyPlanItems.add(StudyPlanItem('it-if501-st$n', 'pl-r$n', 'cl-if501'));
      enrollments.add(ClassEnrollment('en-if501-st$n', 'it-if501-st$n'));
    }
    gradeComponents.addAll(const [
      GradeComponent('gc-1', 'cl-if501', 'Tugas', 30),
      GradeComponent('gc-2', 'cl-if501', 'UTS', 30),
      GradeComponent('gc-3', 'cl-if501', 'UAS', 40),
    ]);
    const tugas = [90.0, 85.0, 78.0, 82.0, 88.0, 76.0];
    const uts = [85.0, 80.0, 75.0, 84.0, 86.0, 79.0];
    for (var i = 0; i < 6; i++) {
      final id = i == 0 ? 'en-if501' : 'en-if501-st${i + 1}';
      grades.add(Grade(id, 'gc-1', tugas[i]));
      grades.add(Grade(id, 'gc-2', uts[i]));
    }
  }

  List<ClassEnrollment> roster(String classId) {
    final items = studyPlanItems
        .where((i) => i.classId == classId)
        .map((i) => i.id)
        .toSet();
    return enrollments.where((e) => items.contains(e.studyPlanItemId)).toList();
  }

  void _offer() {
    const lecturerNames = {
      'cl-if501': 'Dr. Andi Wijaya, M.Kom.',
      'cl-if502': 'Prof. Siti Rahma, Ph.D.',
      'cl-if503': 'Dr. Rina Kartika, M.T.',
    };
    for (final entry in lecturerNames.entries) {
      classInfo[entry.key] = (
        capacity: 40,
        reservedSeats: 0,
        isRequired: true,
        prerequisite: null,
        lecturer: entry.value,
      );
    }

    const offered = [
      ('IF601', 'Keamanan Siber', 3, 1, '08:00', '10:30', 25, true, 'IF402'),
      ('IF602', 'Komputasi Awan', 3, 1, '09:00', '11:30', 20, false, null),
      (
        'IF603',
        'Proyek Perangkat Lunak',
        3,
        3,
        '08:00',
        '10:30',
        18,
        true,
        'IF503',
      ),
      ('IF604', 'Data Mining', 3, 4, '08:00', '10:30', 40, false, null),
      ('IF605', 'Etika Profesi', 2, 5, '08:00', '09:40', 10, true, null),
      ('IF606', 'Visi Komputer', 3, 2, '13:00', '15:30', 22, false, null),
      ('IF607', 'Kewirausahaan', 2, 4, '13:00', '14:40', 12, false, null),
    ];
    for (final (code, name, credits, day, start, end, filled, req, pre)
        in offered) {
      final id = code.toLowerCase();
      courses.add(Course('co-$id', code, name, credits));
      classes.add(CourseClass('cl-$id', 'co-$id', krsSemesterId, 'A'));
      schedules.add(
        ClassSchedule('sc-$id', 'cl-$id', 'A.201', day, start, end),
      );
      classInfo['cl-$id'] = (
        capacity: 40,
        reservedSeats: filled,
        isRequired: req,
        prerequisite: pre,
        lecturer: 'Dr. Andi Wijaya, M.Kom.',
      );
    }
  }

  String _enroll(String code, String name, int semester, [double? score]) {
    final id = code.toLowerCase();
    courses.add(Course('co-$id', code, name, 3));
    classes.add(CourseClass('cl-$id', 'co-$id', 'sm-$semester', 'A'));
    studyPlanItems.add(StudyPlanItem('it-$id', 'pl-$semester', 'cl-$id'));
    enrollments.add(ClassEnrollment('en-$id', 'it-$id'));
    if (score != null) finalGrades.add(FinalGrade('en-$id', score));
    return 'cl-$id';
  }

  void _seed() {
    for (var s = 1; s <= 5; s++) {
      studyPlans.add(StudyPlan('pl-$s', 'st-1', 'sm-$s', 'approved'));
    }
    const fourth = [
      ('IF401', 'Basis Data Lanjut', 91.0),
      ('IF402', 'Jaringan Komputer', 88.0),
      ('IF403', 'Interaksi Manusia Komputer', 83.0),
      ('IF404', 'Sistem Operasi', 87.0),
      ('IF405', 'Analisis & Desain Algoritma', 84.0),
    ];
    for (final (code, name, score) in fourth) {
      _enroll(code, name, 4, score);
    }
    for (var i = 0; i < 27; i++) {
      final semester = i ~/ 9 + 1;
      _enroll(
        'IF$semester${i % 9 + 10}',
        'Mata Kuliah ${i + 1}',
        semester,
        i < 10 ? 88 : 82,
      );
    }
    const current = [
      ('IF501', 'Pemrograman Mobile', 'B.302', 1, '08:00', '10:30'),
      ('IF502', 'Kecerdasan Buatan', 'C.102', 1, '13:00', '15:30'),
      ('IF503', 'Rekayasa Perangkat Lunak', 'A.301', 2, '10:00', '12:30'),
    ];
    for (final (code, name, room, day, start, end) in current) {
      final classId = _enroll(code, name, 5);
      schedules.add(ClassSchedule('sc-$code', classId, room, day, start, end));
    }
    _offer();
    _roster();
    for (final student in students) {
      studyPlans.add(
        StudyPlan('pl-6-${student.id}', student.id, krsSemesterId, 'draft'),
      );
    }
    classLecturers.add((classId: 'cl-if502', lecturerId: 'lc-2'));
    gradeComponents.add(const GradeComponent('gc-4', 'cl-if502', 'UAS', 100));
    classLecturers.add((classId: 'cl-if501', lecturerId: 'lc-1'));
  }
}
