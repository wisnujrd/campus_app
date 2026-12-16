// Backend mode (no DEMO_MODE): features without a Supabase repository show a
// localized "not connected" state instead of raw errors or a wrong message.
import 'package:campus_app/core/errors/error_cause.dart';
import 'package:campus_app/core/errors/feature_unavailable.dart';
import 'package:campus_app/core/config/app_config.dart';
import 'package:campus_app/features/academic/pages/academic_page.dart';
import 'package:campus_app/features/academic/providers/academic_providers.dart';
import 'package:campus_app/features/admin/pages/admin_page.dart';
import 'package:campus_app/features/administration/pages/letter_page.dart';
import 'package:campus_app/features/attendance/pages/attendance_page.dart';
import 'package:campus_app/features/attendance/providers/attendance_providers.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/classes/pages/classes_page.dart';
import 'package:campus_app/features/classes/providers/lecturer_providers.dart';
import 'package:campus_app/features/dashboard/pages/lecturer_dashboard.dart';
import 'package:campus_app/features/dashboard/pages/student_dashboard.dart';
import 'package:campus_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:campus_app/features/elearning/pages/elearning_page.dart';
import 'package:campus_app/features/finance/pages/payment_page.dart';
import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/providers/payment_providers.dart';
import 'package:campus_app/features/grades/pages/grades_page.dart';
import 'package:campus_app/features/notifications/pages/notification_page.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/features/schedule/pages/schedule_page.dart';
import 'package:campus_app/features/study_plan/pages/study_plan_page.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/shared/widgets/app_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';

const _notConnected = 'Fitur ini belum terhubung ke server.';

class _Backend implements AuthRepository {
  _Backend(this.role);
  final UserRole role;

  @override
  Future<AuthAccount> signIn(String email, String password) async => (
    profileId: 'uuid-${role.name}',
    role: role,
    profile: Profile('uuid-${role.name}', 'Backend', '${role.name}@x.test'),
  );

  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

/// A container signed in to a backend account, without Riverpod retries so
/// that failing providers leave no pending timers behind.
Future<ProviderContainer> _signedIn(UserRole role) async {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(_Backend(role))],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.notifier).signIn('e', 'p');
  return container;
}

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container,
  Widget page, {
  Locale locale = const Locale('id'),
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void _expectNotConnected(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.text(_notConnected), findsOneWidget);
  for (final raw in ['Exception', 'Bad state', 'FeatureUnavailable', 'demo']) {
    expect(find.textContaining(raw), findsNothing, reason: raw);
  }
  expect(find.text('Anda tidak memiliki akses ke halaman ini.'), findsNothing);
}

void main() {
  test('the suite runs in backend mode', () {
    expect(AppConfig.demoMode, isFalse);
  });

  group('causedBy', () {
    test('matches direct and provider-wrapped errors', () async {
      expect(causedBy<FeatureUnavailable>(FeatureUnavailable('x')), isTrue);
      expect(causedBy<FeatureUnavailable>(StateError('x')), isFalse);
      expect(causedBy<PaymentIssue>(PaymentIssue.forbidden), isTrue);

      final container = ProviderContainer(retry: (_, _) => null);
      addTearDown(container.dispose);
      Object? direct;
      try {
        container.read(dashboardRepositoryProvider);
      } catch (e) {
        direct = e;
      }
      expect(direct, isNot(isA<FeatureUnavailable>()));
      expect(causedBy<FeatureUnavailable>(direct!), isTrue);

      Object? nested;
      try {
        await container.read(studentSummaryProvider.future);
      } catch (e) {
        nested = e;
      }
      expect(causedBy<FeatureUnavailable>(nested!), isTrue);
      expect(causedBy<PaymentIssue>(nested), isFalse);
    });

    test('backend repositories fail as unavailable, without retries', () async {
      final container = await _signedIn(UserRole.student);
      final repositories = <ProviderListenable<Object?>>[
        academicRepositoryProvider,
        attendanceRepositoryProvider,
        dashboardRepositoryProvider,
        lecturerRepositoryProvider,
        paymentRepositoryProvider,
      ];
      for (final repository in repositories) {
        Object? error;
        try {
          container.read(repository);
        } catch (e) {
          error = e;
        }
        expect(causedBy<FeatureUnavailable>(error!), isTrue);
      }
      expect(ProviderContainer.defaultRetry(0, FeatureUnavailable('x')), null);
      expect(
        ProviderContainer.defaultRetry(0, PaymentIssue.forbidden),
        isNotNull,
      );
    });
  });

  group('error state view', () {
    testWidgets('other errors show a generic message and retry', (
      tester,
    ) async {
      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ErrorStateView(
              error: StateError('secret detail'),
              onRetry: () => retried++,
            ),
          ),
        ),
      );
      expect(find.text('Data tidak dapat dimuat.'), findsOneWidget);
      expect(find.textContaining('secret detail'), findsNothing);
      await tester.tap(find.text('Coba lagi'));
      expect(retried, 1);
    });

    testWidgets('not connected has no retry and is translated', (tester) async {
      final container = await _signedIn(UserRole.student);
      await _pump(
        tester,
        container,
        const StudentDashboard(),
        locale: const Locale('en'),
      );
      expect(
        find.text('This feature is not connected to the server yet.'),
        findsOneWidget,
      );
      expect(find.text('Not connected yet'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
    });
  });

  final pages = <UserRole, Map<String, Widget>>{
    UserRole.student: {
      'dashboard': const StudentDashboard(),
      'schedule': const SchedulePage(),
      'elearning': const ElearningPage(),
      'academic': const AcademicPage(),
      'grades': const GradesPage(),
      'study plan': const StudyPlanPage(),
      'attendance': const AttendancePage(),
      'finance': const PaymentPage(),
      'letters': const LetterPage(),
      'notifications': const NotificationPage(),
    },
    UserRole.lecturer: {
      'dashboard': const LecturerDashboard(),
      'classes': const ClassesPage(),
      'schedule': const SchedulePage(),
      'elearning': const ElearningPage(),
      'attendance': const AttendancePage(),
      'notifications': const NotificationPage(),
    },
    UserRole.admin: {
      'dashboard': const AdminPage(),
      'users': const AdminPage(section: 'users'),
      'letters': const LetterPage(),
      'notifications': const NotificationPage(),
    },
  };
  for (final MapEntry(key: role, value: byName) in pages.entries) {
    group('backend ${role.name}', () {
      for (final MapEntry(key: name, value: page) in byName.entries) {
        testWidgets('$name is not connected', (tester) async {
          final container = await _signedIn(role);
          await _pump(tester, container, page);
          _expectNotConnected(tester);
        });
      }
    });
  }

  testWidgets('demo admin page keeps the access message for other roles', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_Backend(UserRole.student)),
        campusServicesDemo.overrideWithValue(true),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    await container.read(sessionProvider.notifier).signIn('e', 'p');
    await _pump(tester, container, const AdminPage());
    expect(find.text('Anda tidak memiliki akses ke halaman ini.'), findsOne);
    expect(find.text(_notConnected), findsNothing);
  });
}
