import 'dart:math' as math;

enum AttendanceIssue implements Exception {
  forbidden,
  notEnrolled,
  invalidSettings,
  unplanned,
  futureMeeting,
  alreadyOpen,
  closed,
  expired,
  invalidToken,
  expiredToken,
  outside,
  duplicate,
  denied,
  unsupported,
  locationOff,
  locationFailed,
  inaccurateLocation,
  staleLocation,
  cameraFailed,
  unavailable,
}

class Coordinates {
  const Coordinates(
    this.latitude,
    this.longitude, {
    this.accuracy,
    this.sampledAt,
  });
  final double? accuracy;
  final DateTime? sampledAt;
  final double latitude, longitude;
  bool get valid => latitude.abs() <= 90 && longitude.abs() <= 180;

  double distanceTo(Coordinates other) {
    const rad = math.pi / 180;
    final a =
        math.pow(math.sin((other.latitude - latitude) * rad / 2), 2) +
        math.cos(latitude * rad) *
            math.cos(other.latitude * rad) *
            math.pow(math.sin((other.longitude - longitude) * rad / 2), 2);
    return 12742000 * math.asin(math.sqrt(a.clamp(0, 1)));
  }
}

class ClassMeeting {
  const ClassMeeting(
    this.classId,
    this.number, {
    this.backendId,
    this.topic = '',
  });
  final String? backendId;
  final String topic;
  final String classId;
  final int number;
  String get id => backendId ?? '$classId:$number';
}

class AttendanceSession {
  AttendanceSession(
    this.id,
    this.meeting,
    this.start,
    this.end,
    this.center,
    this.radius, {
    this.closedAt,
  });
  final String id;
  final ClassMeeting meeting;
  final DateTime start, end;
  final Coordinates center;
  final double radius;
  final DateTime? closedAt;
  bool get closed => closedAt != null;
  AttendanceSession endingAt(DateTime time) => AttendanceSession(
    id,
    meeting,
    start,
    end,
    center,
    radius,
    closedAt: time,
  );
  bool active(DateTime now) =>
      !closed && !now.isBefore(start) && now.isBefore(end);
  int slot(DateTime now) => now.difference(start).inSeconds ~/ 30;
  DateTime tokenEnd(DateTime now) {
    final next = start.add(Duration(seconds: (slot(now) + 1) * 30));
    return next.isBefore(end) ? next : end;
  }
}

class AttendanceRecord {
  const AttendanceRecord(
    this.sessionId,
    this.enrollmentId,
    this.time,
    this.simulated,
  );
  final String sessionId, enrollmentId;
  final DateTime time;
  final bool simulated;
}

typedef AttendanceClass = ({String id, String title, int size});
typedef Presence = ({String name, String nim, AttendanceRecord record});

class MeetingReport {
  const MeetingReport(this.meeting, this.latest, this.present);
  final ClassMeeting meeting;
  final AttendanceSession latest;
  // Only the signed-in student's own record is returned on student views.
  final List<Presence> present;
}

class AttendanceQr {
  const AttendanceQr(this.value, this.expiresAt);
  final String value;
  final DateTime expiresAt;
}
