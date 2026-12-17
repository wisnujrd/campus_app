import 'dart:async';

import '../../notifications/models/campus_notice.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import '../models/attendance.dart';
import '../services/attendance_services.dart';

abstract interface class AttendanceRepository {
  FutureOr<List<AttendanceClass>> classes();
  FutureOr<List<MeetingReport>> reports(String classId);
  FutureOr<AttendanceSession> open(
    String classId,
    int meeting,
    int minutes,
    Coordinates center,
    double radius,
  );
  FutureOr<void> close(String id);
  FutureOr<String> displayToken(String id);
  String simulateScan(String id);
  FutureOr<void> attend(
    String id,
    String token,
    Coordinates position, {
    required bool simulated,
  });
}

class MockAttendanceRepository implements AttendanceRepository {
  MockAttendanceRepository(
    this._db,
    this.profile,
    this.role,
    this.clock,
    this._qr, {
    this.changed,
  });
  final MockDatabase _db;
  final String profile;
  final UserRole role;
  final AttendanceClock clock;
  final QrService _qr;
  final void Function()? changed;

  Student _student(ClassEnrollment e) {
    final item = _db.studyPlanItems.singleWhere(
      (i) => i.id == e.studyPlanItemId,
    );
    final plan = _db.studyPlans.singleWhere((p) => p.id == item.studyPlanId);
    return _db.students.singleWhere((s) => s.id == plan.studentId);
  }

  ClassEnrollment? _own(String id) =>
      _db.roster(id).where((e) => _student(e).profileId == profile).firstOrNull;

  bool _allowed(String id) {
    if (!_db.classes.any(
      (c) => c.id == id && c.semesterId == _db.currentSemesterId,
    )) {
      return false;
    }
    if (role == UserRole.student) return _own(id) != null;
    return role == UserRole.lecturer &&
        _db.lecturers.any(
          (l) =>
              l.profileId == profile &&
              _db.classLecturers.any(
                (a) => a.lecturerId == l.id && a.classId == id,
              ),
        );
  }

  void _require(String id, UserRole expected) {
    if (role != expected) throw AttendanceIssue.forbidden;
    if (!_allowed(id)) {
      throw role == UserRole.student
          ? AttendanceIssue.notEnrolled
          : AttendanceIssue.forbidden;
    }
  }

  @override
  List<AttendanceClass> classes() => [
    for (final c in _db.classes)
      if (_allowed(c.id))
        (
          id: c.id,
          title: _db.courses
              .singleWhere((course) => course.id == c.courseId)
              .name,
          size: _db.roster(c.id).length,
        ),
  ];

  AttendanceSession _session(String id, UserRole expected) {
    final s = _db.attendanceSessions.where((s) => s.id == id).firstOrNull;
    if (s == null) throw AttendanceIssue.closed;
    _require(s.meeting.classId, expected);
    return s;
  }

  void _active(AttendanceSession s, DateTime now) {
    if (s.closed) throw AttendanceIssue.closed;
    if (!s.active(now)) throw AttendanceIssue.expired;
  }

  @override
  AttendanceSession open(
    String classId,
    int meeting,
    int minutes,
    Coordinates center,
    double radius,
  ) {
    _require(classId, UserRole.lecturer);
    if (meeting < 1 ||
        meeting > 52 ||
        minutes < 1 ||
        minutes > 1440 ||
        !center.valid ||
        !radius.isFinite ||
        radius <= 0 ||
        radius > 10000) {
      throw AttendanceIssue.invalidSettings;
    }
    final now = clock();
    if (_db.attendanceSessions.any(
      (s) => s.meeting.classId == classId && s.active(now),
    )) {
      throw AttendanceIssue.alreadyOpen;
    }
    final plans = _db.plannedMeetings.where((m) => m.classId == classId);
    final planned = plans.where((m) => m.number == meeting).firstOrNull;
    if (plans.isNotEmpty && planned == null) throw AttendanceIssue.unplanned;
    if (planned != null && !planned.canOpen(now)) {
      throw AttendanceIssue.futureMeeting;
    }
    final key = ClassMeeting(
      classId,
      meeting,
      backendId: planned?.id,
      topic: planned?.topic ?? '',
    );

    final m = _db.meetings.putIfAbsent(key.id, () => key);
    final s = AttendanceSession(
      'as-${_db.attendanceSessions.length + 1}',
      m,
      now,
      now.add(Duration(minutes: minutes)),
      center,
      radius,
    );
    _db.attendanceSessions.add(s);
    for (final recipient in _db.classRecipients(classId)) {
      _db.notify(
        recipient,
        NoticeKind.attendance,
        NoticeEvent.attendanceOpened,
        s.id,
        '/attendance',
        classId,
        now,
      );
    }
    changed?.call();
    return s;
  }

  @override
  void close(String id) {
    final s = _session(id, UserRole.lecturer);
    final now = clock();
    _active(s, now);
    _db.attendanceSessions[_db.attendanceSessions.indexOf(s)] = s.endingAt(now);
    changed?.call();
  }

  String _code(String id, UserRole expected) {
    final s = _session(id, expected);
    final now = clock();
    _active(s, now);
    return _qr.token(s, now);
  }

  @override
  String displayToken(String id) => _code(id, UserRole.lecturer);
  @override
  String simulateScan(String id) => _code(id, UserRole.student);

  Iterable<AttendanceRecord> _records(ClassMeeting meeting) {
    final ids = _db.attendanceSessions
        .where((s) => s.meeting.id == meeting.id)
        .map((s) => s.id)
        .toSet();
    return _db.attendanceRecords.where((r) => ids.contains(r.sessionId));
  }

  @override
  void attend(
    String id,
    String token,
    Coordinates position, {
    required bool simulated,
  }) {
    final s = _session(id, UserRole.student);
    final now = clock();
    _active(s, now);
    final enrollment = _own(s.meeting.classId)!;
    if (_records(s.meeting).any((r) => r.enrollmentId == enrollment.id)) {
      throw AttendanceIssue.duplicate;
    }
    _qr.verify(s, now, token);
    if (!position.valid) throw AttendanceIssue.locationFailed;
    if (s.center.distanceTo(position) > s.radius) throw AttendanceIssue.outside;
    _db.attendanceRecords.add(
      AttendanceRecord(id, enrollment.id, now, simulated),
    );
    _db.notify(
      profile,
      NoticeKind.attendance,
      NoticeEvent.attendanceRecorded,
      id,
      '/attendance',
      s.meeting.classId,
      now,
    );
    changed?.call();
  }

  Presence _presence(AttendanceRecord r) {
    final student = _student(
      _db.enrollments.singleWhere((e) => e.id == r.enrollmentId),
    );
    final user = _db.profiles.singleWhere((p) => p.id == student.profileId);
    return (name: user.fullName, nim: student.nim, record: r);
  }

  @override
  List<MeetingReport> reports(String classId) {
    _require(classId, role);
    final latest = <String, AttendanceSession>{};
    for (final s in _db.attendanceSessions.reversed) {
      if (s.meeting.classId == classId) {
        latest.putIfAbsent(s.meeting.id, () => s);
      }
    }
    final own = role == UserRole.student ? _own(classId)!.id : null;
    return [
      for (final s in latest.values)
        MeetingReport(s.meeting, s, [
          for (final r in _records(s.meeting))
            if (own == null || r.enrollmentId == own) _presence(r),
        ]),
    ];
  }
}
