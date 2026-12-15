import 'dart:math';
import '../models/attendance.dart';

typedef AttendanceClock = DateTime Function();

abstract interface class LocationService {
  Future<Coordinates> locate();
}

class DemoLocation implements LocationService {
  const DemoLocation(this.center, {this.outside = false});
  final Coordinates center;
  final bool outside;
  @override
  Future<Coordinates> locate() async => outside
      ? Coordinates(
          center.latitude + (center.latitude > 0 ? -1 : 1),
          center.longitude,
        )
      : center;
}

abstract interface class QrService {
  String token(AttendanceSession session, DateTime now);
  void verify(AttendanceSession session, DateTime now, String value);
}

/// Process-local mock. No server trust or cross-device synchronization.
class DemoQr implements QrService {
  final _random = Random.secure();
  final _tokens = <String, String>{};
  @override
  String token(AttendanceSession session, DateTime now) {
    final slot = session.slot(now);
    final key = 'KO1:${session.id}:$slot';
    return _tokens.putIfAbsent(
      key,
      () =>
          '$key:${List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, "0")).join()}',
    );
  }

  @override
  void verify(AttendanceSession session, DateTime now, String value) {
    if (value == token(session, now)) return;
    final parts = value.split(':');
    if (parts.length == 4 &&
        parts[1] == session.id &&
        _tokens[parts.take(3).join(':')] == value) {
      throw AttendanceIssue.expiredToken;
    }
    throw AttendanceIssue.invalidToken;
  }
}
