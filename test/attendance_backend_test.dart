import 'dart:convert';

import 'package:campus_app/features/attendance/models/attendance.dart';
import 'package:campus_app/features/attendance/pages/attendance_page.dart';
import 'package:campus_app/features/attendance/providers/attendance_providers.dart';
import 'package:campus_app/features/attendance/repositories/attendance_repository.dart';
import 'package:campus_app/features/attendance/repositories/supabase_attendance_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _now = DateTime.utc(2026, 12, 17, 9);

http.Response _json(http.Request request, Object data, [int code = 200]) =>
    http.Response(
      jsonEncode(data),
      code,
      headers: {'content-type': 'application/json'},
      request: request,
    );

Map<String, dynamic> _overview() => {
  'server_now': _now.toIso8601String(),
  'classes': [
    {
      'id': 'class-id',
      'title': 'Pemrograman Mobile',
      'size': 2,
      'reports': [
        {
          'number': 3,
          'session': {
            'id': 'session-id',
            'starts_at': _now.toIso8601String(),
            'ends_at': _now.add(const Duration(minutes: 1)).toIso8601String(),
            'latitude': -6.2,
            'longitude': 106,
            'radius_m': 100,
          },
          'present': [],
        },
      ],
    },
  ],
};

class _StudentSession extends SessionNotifier {
  @override
  UserRole? build() => UserRole.student;
}

class _StudentAttendance implements AttendanceRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'overview and QR use server timestamps without exposing a signer',
    () async {
      final client = SupabaseClient(
        'http://127.0.0.1:54321',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/attendance_overview')) {
            return _json(request, _overview());
          }
          expect(request.url.path, endsWith('/issue_attendance_qr'));
          expect(jsonDecode(request.body), {'target_session': 'session-id'});
          return _json(request, {
            'server_now': _now.toIso8601String(),
            'expires_at': _now
                .add(const Duration(seconds: 30))
                .toIso8601String(),
            'token': 'opaque-from-server',
          });
        }),
      );
      addTearDown(client.dispose);
      final local = _now.subtract(const Duration(minutes: 2));
      final container = ProviderContainer(
        overrides: [
          attendanceDemoProvider.overrideWithValue(false),
          attendanceClockProvider.overrideWithValue(() => local),
          supabaseClientProvider.overrideWithValue(client),
          sessionProvider.overrideWith(_StudentSession.new),
          currentProfileProvider.overrideWithValue(
            const Profile('student', 'Mahasiswa', 's@example.test'),
          ),
        ],
      );
      addTearDown(container.dispose);
      final repo =
          container.read(attendanceRepositoryProvider)
              as SupabaseAttendanceRepository;
      final data = await repo.overview();
      expect(repo.serverOffset, const Duration(minutes: 2));
      expect(data.keys.single.size, 2);
      expect(data.values.single.single.meeting.number, 3);
      final qr = await repo.issue('session-id');
      expect(qr.value, 'opaque-from-server');
      expect(qr.expiresAt, local.add(const Duration(seconds: 30)));
    },
  );

  test('device sample is forwarded and server GPS error is surfaced', () async {
    var calls = 0;
    final client = SupabaseClient(
      'http://127.0.0.1:54321',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        calls++;
        expect(request.url.path, endsWith('/submit_attendance'));
        expect(jsonDecode(request.body), {
          'target_session': 'session-id',
          'qr_token': 'opaque-from-server',
          'gps_lat': -6.2,
          'gps_lon': 106,
          'accuracy_m': 51,
          'sampled_at': _now.toIso8601String(),
        });
        return _json(request, {
          'code': '22023',
          'message': 'attendance_accuracy',
        }, 400);
      }),
    );
    addTearDown(client.dispose);
    final repo = SupabaseAttendanceRepository(client, () => _now);
    final point = Coordinates(-6.2, 106, accuracy: 51, sampledAt: _now);
    await expectLater(
      repo.attend('session-id', 'opaque-from-server', point, simulated: true),
      throwsA(AttendanceIssue.forbidden),
    );
    await expectLater(
      repo.attend('session-id', 'opaque-from-server', point, simulated: false),
      throwsA(AttendanceIssue.inaccurateLocation),
    );
    expect(calls, 1);
  });

  testWidgets(
    'backend student sees active session without simulation controls',
    (tester) async {
      const course = (id: 'class-id', title: 'Pemrograman Mobile', size: 2);
      const meeting = ClassMeeting('class-id', 3);
      final session = AttendanceSession(
        'session-id',
        meeting,
        _now,
        _now.add(const Duration(minutes: 1)),
        const Coordinates(-6.2, 106),
        100,
      );
      final container = ProviderContainer(
        overrides: [
          attendanceDemoProvider.overrideWithValue(false),
          attendanceEventsProvider.overrideWith((ref) => const Stream.empty()),
          attendanceClockProvider.overrideWithValue(() => _now),
          attendanceRepositoryProvider.overrideWithValue(_StudentAttendance()),
          attendanceReportsProvider.overrideWith(
            (ref) async => {
              course: [MeetingReport(meeting, session, const [])],
            },
          ),
          sessionProvider.overrideWith(_StudentSession.new),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: AttendancePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pemrograman Mobile'), findsWidgets);
      expect(find.textContaining('Realtime is disconnected'), findsOneWidget);
      expect(find.textContaining('Simulate QR'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
