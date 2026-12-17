import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/attendance.dart';
import 'attendance_repository.dart';

class SupabaseAttendanceRepository implements AttendanceRepository {
  SupabaseAttendanceRepository(this.client, this.clock);

  final SupabaseClient client;
  final DateTime Function() clock;
  Duration serverOffset = Duration.zero;

  Future<dynamic> _rpc(String name, [Map<String, dynamic>? params]) async {
    try {
      return await client.rpc(name, params: params);
    } on PostgrestException catch (error) {
      throw switch (error.message) {
        'attendance_forbidden' => AttendanceIssue.forbidden,
        'not_enrolled' => AttendanceIssue.notEnrolled,
        'attendance_settings' => AttendanceIssue.invalidSettings,
        'attendance_unplanned' => AttendanceIssue.unplanned,
        'attendance_future_meeting' => AttendanceIssue.futureMeeting,
        'attendance_already_open' => AttendanceIssue.alreadyOpen,
        'attendance_closed' => AttendanceIssue.closed,
        'session_inactive' => AttendanceIssue.expired,
        'attendance_token' => AttendanceIssue.invalidToken,
        'expired_qr_slot' => AttendanceIssue.expiredToken,
        'outside_geofence' => AttendanceIssue.outside,
        'attendance_duplicate' => AttendanceIssue.duplicate,
        'attendance_accuracy' => AttendanceIssue.inaccurateLocation,
        'attendance_location_age' => AttendanceIssue.staleLocation,
        'invalid_location' => AttendanceIssue.locationFailed,
        _ => AttendanceIssue.unavailable,
      };
    } catch (_) {
      throw AttendanceIssue.unavailable;
    }
  }

  DateTime _date(dynamic value) => DateTime.parse(value as String).toLocal();

  AttendanceSession _session(Map<String, dynamic> row, ClassMeeting meeting) =>
      AttendanceSession(
        row['id'] as String,
        meeting,
        _date(row['starts_at']),
        _date(row['ends_at']),
        Coordinates(
          (row['latitude'] as num).toDouble(),
          (row['longitude'] as num).toDouble(),
        ),
        (row['radius_m'] as num).toDouble(),
        closedAt: row['closed_at'] == null ? null : _date(row['closed_at']),
      );

  Future<Map<AttendanceClass, List<MeetingReport>>> overview() async {
    final started = clock();
    final data = await _rpc('attendance_overview') as Map<String, dynamic>;
    serverOffset = _date(
      data['server_now'],
    ).difference(started.add(clock().difference(started) ~/ 2));
    return {
      for (final course in data['classes'] as List)
        (
          id: course['id'] as String,
          title: course['title'] as String,
          size: course['size'] as int,
        ): [
          for (final report in course['reports'] as List)
            _report(course['id'] as String, report as Map<String, dynamic>),
        ],
    };
  }

  MeetingReport _report(String classId, Map<String, dynamic> report) {
    final meeting = ClassMeeting(
      classId,
      report['number'] as int,
      backendId: report['meeting_id'] as String?,
      topic: report['topic'] as String? ?? '',
    );
    return MeetingReport(meeting, _session(report['session'], meeting), [
      for (final item in report['present'] as List)
        (
          name: item['name'] as String,
          nim: item['nim'] as String,
          record: AttendanceRecord(
            item['session_id'] as String,
            item['enrollment_id'] as String,
            _date(item['checked_at']),
            false,
          ),
        ),
    ]);
  }

  @override
  Future<List<AttendanceClass>> classes() async =>
      (await overview()).keys.toList();

  @override
  Future<List<MeetingReport>> reports(String classId) async =>
      (await overview()).entries
          .where((entry) => entry.key.id == classId)
          .firstOrNull
          ?.value ??
      (throw AttendanceIssue.forbidden);

  @override
  Future<AttendanceSession> open(
    String classId,
    int meeting,
    int minutes,
    Coordinates center,
    double radius,
  ) async {
    if (!center.valid || !radius.isFinite || radius % 1 != 0) {
      throw AttendanceIssue.invalidSettings;
    }
    final id = await _rpc('open_attendance', {
      'target_class': classId,
      'meeting_number': meeting,
      'duration_minutes': minutes,
      'center_lat': center.latitude,
      'center_lon': center.longitude,
      'radius': radius.toInt(),
    });
    return (await reports(classId)).firstWhere((r) => r.latest.id == id).latest;
  }

  @override
  Future<void> close(String id) async {
    await _rpc('close_attendance', {'target_session': id});
  }

  Future<AttendanceQr> issue(String id) async {
    final started = clock();
    final row = await _rpc('issue_attendance_qr', {'target_session': id});
    final lifetime = _date(
      row['expires_at'],
    ).difference(_date(row['server_now']));
    // Subtract the full round trip so a delayed response never extends a QR.
    return AttendanceQr(row['token'] as String, started.add(lifetime));
  }

  @override
  Future<String> displayToken(String id) async => (await issue(id)).value;

  @override
  String simulateScan(String id) => throw AttendanceIssue.forbidden;

  @override
  Future<void> attend(
    String id,
    String token,
    Coordinates position, {
    required bool simulated,
  }) async {
    if (simulated) throw AttendanceIssue.forbidden;
    await _rpc('submit_attendance', {
      'target_session': id,
      'qr_token': token,
      'gps_lat': position.latitude,
      'gps_lon': position.longitude,
      'accuracy_m': position.accuracy,
      'sampled_at': position.sampledAt?.toUtc().toIso8601String(),
    });
  }
}
