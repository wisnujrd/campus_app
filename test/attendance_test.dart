import 'package:campus_app/features/attendance/models/attendance.dart';
import 'package:campus_app/features/attendance/repositories/attendance_repository.dart';
import 'package:campus_app/features/attendance/services/attendance_services.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const center = Coordinates(-6.2, 106.8);
  const id = 'cl-if501';
  late MockDatabase db;
  late DateTime now;
  late DemoQr qr;
  late MockAttendanceRepository teacher, student, other;
  MockAttendanceRepository repo(String profile, UserRole role) =>
      MockAttendanceRepository(db, profile, role, () => now, qr);
  AttendanceSession open() => teacher.open(id, 7, 2, center, 100);
  void check(AttendanceSession s, String value, [Coordinates point = center]) =>
      student.attend(s.id, value, point, simulated: true);
  setUp(() {
    db = MockDatabase();
    now = DateTime.utc(2026, 12, 15, 9, 0, 17);
    qr = DemoQr();
    teacher = repo('pr-lecturer', UserRole.lecturer);
    other = repo('pr-lecturer2', UserRole.lecturer);
    student = repo('pr-student', UserRole.student);
  });

  test(
    'same QR through 29.999s, rotation at 30s and bad or expired codes rejected',
    () {
      final s = open();
      final code = teacher.displayToken(s.id);
      now = now.add(const Duration(milliseconds: 29999));
      expect(student.simulateScan(s.id), code);
      now = now.add(const Duration(milliseconds: 1));
      expect(teacher.displayToken(s.id), isNot(code));
      expect(() => check(s, code), throwsA(AttendanceIssue.expiredToken));
      expect(() => check(s, 'bad'), throwsA(AttendanceIssue.invalidToken));
      expect(db.attendanceRecords, isEmpty);
      check(s, teacher.displayToken(s.id));
    },
  );
  test(
    'active, one per class, closed and automatic expiry at exact boundary',
    () {
      final s = open();
      expect(s.active(now), isTrue);
      expect(open, throwsA(AttendanceIssue.alreadyOpen));
      final token = student.simulateScan(s.id);
      teacher.close(s.id);
      expect(teacher.reports(id).single.latest.active(now), isFalse);
      expect(() => check(s, token), throwsA(AttendanceIssue.closed));
      final next = open();
      expect(() => check(next, token), throwsA(AttendanceIssue.invalidToken));
      now = next.end;
      expect(next.active(now), isFalse);
      expect(() => check(next, token), throwsA(AttendanceIssue.expired));
      expect(
        () => teacher.displayToken(next.id),
        throwsA(AttendanceIssue.expired),
      );
    },
  );
  test('distance in meters, nonfinite coordinates and simulation', () async {
    final s = open();
    final token = student.simulateScan(s.id);
    final far = await const DemoLocation(center, outside: true).locate();
    expect(() => check(s, token, far), throwsA(AttendanceIssue.outside));
    expect(
      () => check(s, token, const Coordinates(double.nan, 0)),
      throwsA(AttendanceIssue.locationFailed),
    );
    expect(
      () => check(s, token, const Coordinates(-6.201, 106.8)),
      throwsA(AttendanceIssue.outside),
    );
    check(s, token, const Coordinates(-6.2008, 106.8));
  });
  test('no cross-class reads, opening, QR access or closure', () {
    final s = open();
    expect(() => other.reports(id), throwsA(AttendanceIssue.forbidden));
    expect(() => other.displayToken(s.id), throwsA(AttendanceIssue.forbidden));
    expect(() => other.close(s.id), throwsA(AttendanceIssue.forbidden));
    expect(
      () => other.open(id, 8, 5, center, 20),
      throwsA(AttendanceIssue.forbidden),
    );
    expect(
      () => student.open(id, 8, 5, center, 20),
      throwsA(AttendanceIssue.forbidden),
    );
    db.classLecturers.clear();
    expect(() => teacher.close(s.id), throwsA(AttendanceIssue.forbidden));
    expect(teacher.classes(), isEmpty);
  });
  test('non-enrolled student cannot see or attend IF502', () {
    final s = other.open('cl-if502', 1, 10, center, 100);
    final peer = repo('pr-st2', UserRole.student);
    expect(peer.classes().single.id, id);
    expect(
      () => peer.reports('cl-if502'),
      throwsA(AttendanceIssue.notEnrolled),
    );
    expect(
      () =>
          peer.attend(s.id, other.displayToken(s.id), center, simulated: false),
      throwsA(AttendanceIssue.notEnrolled),
    );
  });
  test('live recap, private history, duplicate across reopened sessions', () {
    final peer = repo('pr-st2', UserRole.student);
    final s = open();
    final token = teacher.displayToken(s.id);
    check(s, token);
    expect(() => check(s, token), throwsA(AttendanceIssue.duplicate));
    expect(peer.reports(id).single.present, isEmpty);
    peer.attend(s.id, token, center, simulated: false);
    expect(teacher.reports(id).single.present, hasLength(2));
    expect(student.reports(id).single.present.single.name, 'Budi Santoso');
    teacher.close(s.id);
    final next = open();
    expect(
      () => check(next, student.simulateScan(next.id)),
      throwsA(AttendanceIssue.duplicate),
    );
    expect(teacher.reports(id), hasLength(1));
    teacher.close(next.id);
    teacher.open(id, 8, 10, center, 100);
    expect(student.reports(id), hasLength(2));
  });
  test('invalid settings create no session', () {
    for (final radius in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
        () => teacher.open(id, 7, 1, center, radius),
        throwsA(AttendanceIssue.invalidSettings),
      );
    }
    expect(
      () => teacher.open(id, 0, 0, center, 1),
      throwsA(AttendanceIssue.invalidSettings),
    );
    expect(
      () => teacher.open(id, 1, 1, const Coordinates(91, 0), 1),
      throwsA(AttendanceIssue.invalidSettings),
    );
    expect(db.attendanceSessions, isEmpty);
  });
}
