import 'package:campus_app/features/attendance/models/attendance.dart';
import 'package:campus_app/features/attendance/pages/attendance_page.dart';
import 'package:campus_app/features/attendance/providers/attendance_providers.dart';
import 'package:campus_app/features/attendance/services/attendance_services.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/shared/providers/mock_database_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _Denied implements LocationService {
  @override
  Future<Coordinates> locate() async => throw AttendanceIssue.denied;
}

void main() {
  testWidgets('projector follows the session and hides expired QR', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var now = DateTime(2026, 12, 15, 9);
    final db = MockDatabase();
    final container = ProviderContainer(
      overrides: [
        attendanceDemoProvider.overrideWithValue(true),
        attendanceClockProvider.overrideWithValue(() => now),
        mockDatabaseProvider.overrideWithValue(db),
        authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(sessionProvider.notifier)
        .signIn(
          MockDatabase.accounts[UserRole.lecturer]!,
          MockDatabase.demoPassword,
        );
    final repo = container.read(attendanceRepositoryProvider);
    final session = await repo.open(
      'cl-if501',
      7,
      2,
      const Coordinates(-6, 106),
      50,
    );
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
    Future<void> project() async {
      final button = find.text('Projector mode');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await project();
    expect(find.text('Pemrograman Mobile'), findsOneWidget);
    expect(tester.getSize(find.byType(QrImageView)).width, greaterThan(550));
    expect(find.text('02:00'), findsOneWidget);
    final first = await repo.displayToken(session.id);
    now = now.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('01:30'), findsOneWidget);
    expect(find.text('00:30'), findsOneWidget);
    expect(find.byKey(const ValueKey(1)), findsOneWidget);
    expect(await repo.displayToken(session.id), isNot(first));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Close session'), findsOneWidget);
    await project();
    now = session.end;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('The session has expired.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'two active observers share a QR and see new attendance without reloading',
    () async {
      final db = MockDatabase();
      Future<ProviderContainer> openScope(UserRole role) async {
        final scope = ProviderContainer(
          overrides: [
            mockDatabaseProvider.overrideWithValue(db),
            attendanceDemoProvider.overrideWithValue(true),
            attendanceClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 15),
            ),
            authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
          ],
        );
        addTearDown(scope.dispose);
        await scope
            .read(sessionProvider.notifier)
            .signIn(MockDatabase.accounts[role]!, MockDatabase.demoPassword);
        scope.listen(attendanceReportsProvider, (_, _) {});
        return scope;
      }

      final lecturer = await openScope(UserRole.lecturer);
      final student = await openScope(UserRole.student);
      final teacherRepo = lecturer.read(attendanceRepositoryProvider);
      final studentRepo = student.read(attendanceRepositoryProvider);
      expect(
        (await student.read(
          attendanceReportsProvider.future,
        )).values.expand((v) => v),
        isEmpty,
      );
      const center = Coordinates(-6.2, 106.8);
      final session = await teacherRepo.open('cl-if501', 1, 5, center, 50);
      expect(
        (await lecturer.read(
          attendanceReportsProvider.future,
        )).values.single.single.present,
        isEmpty,
      );
      final visible = (await student.read(
        attendanceReportsProvider.future,
      )).values.expand((v) => v).single;
      expect(visible.latest.id, session.id);
      await studentRepo.attend(
        session.id,
        await teacherRepo.displayToken(session.id),
        center,
        simulated: true,
      );
      final report = (await lecturer.read(
        attendanceReportsProvider.future,
      )).values.single.single;
      expect(report.present.single.name, 'Budi Santoso');
    },
  );

  testWidgets(
    'one in-memory session survives role switches, refreshes QR and updates report',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 820);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var now = DateTime(2026, 12, 15, 8);
      final db = MockDatabase();
      final container = ProviderContainer(
        overrides: [
          attendanceDemoProvider.overrideWithValue(true),
          attendanceClockProvider.overrideWithValue(() => now),
          mockDatabaseProvider.overrideWithValue(db),
          authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
          deviceLocationProvider.overrideWithValue(_Denied()),
        ],
      );
      addTearDown(container.dispose);
      final session = container.read(sessionProvider.notifier);
      Future<void> login(UserRole role) async {
        await tester.pumpWidget(const SizedBox.shrink());
        session.signOut();
        await session.signIn(
          MockDatabase.accounts[role]!,
          MockDatabase.demoPassword,
        );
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
      }

      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await login(UserRole.lecturer);
      await tap('Open session');
      await tap('Use device location');
      expect(find.textContaining('Permission denied'), findsOneWidget);
      await tap('Open session');
      expect(find.byType(QrImageView), findsOneWidget);
      final repo = container.read(attendanceRepositoryProvider);
      final id = db.attendanceSessions.single.id;
      final first = await repo.displayToken(id);
      now = now.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(await repo.displayToken(id), isNot(first));
      expect(find.textContaining('14:30'), findsOneWidget);
      await login(UserRole.student);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Projector mode'), findsNothing);
      await tap('Simulate QR · Outside radius');
      expect(find.textContaining('outside the class radius'), findsOneWidget);
      expect(db.attendanceRecords, isEmpty);
      await tap('Simulate QR · Inside radius');
      expect(db.attendanceRecords.single.simulated, isTrue);
      // The overall summary and IF501 recap should agree.
      expect(find.text('Present · 1 / 1'), findsNWidgets(2));
      await login(UserRole.lecturer);
      expect(find.textContaining('Budi Santoso'), findsOneWidget);
      await tap('Close session');
      expect(find.byType(QrImageView), findsNothing);
      expect(find.textContaining('1/6'), findsOneWidget);
      await login(UserRole.student);
      expect(find.text('No active sessions.'), findsOneWidget);
      expect(find.text('Present · 1 / 1'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
