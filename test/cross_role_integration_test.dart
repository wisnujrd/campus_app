import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/attendance/repositories/attendance_repository.dart';
import 'package:campus_app/features/attendance/models/attendance.dart';
import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/elearning/repositories/learning_repository.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/services/payment_gateway.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/repositories/notification_repository.dart';
import 'package:campus_app/features/notifications/pages/notification_page.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/shared/providers/mock_database_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'shared academic, attendance, learning and payment events update only their recipients',
    () async {
      final db = MockDatabase();
      final now = DateTime.utc(2026, 12, 16, 9);
      DateTime clock() => now;
      const student = 'pr-student', teacher = 'pr-lecturer', peer = 'pr-st2';
      final academic = MockAcademicRepository(db, student);
      await academic.setPlanned('cl-if605', true);
      await academic.submitPlan();
      final learner = MockLearningRepository(
        db,
        student,
        UserRole.student,
        clock,
        MockLearningStorage(),
      );
      final lecturer = MockLearningRepository(
        db,
        teacher,
        UserRole.lecturer,
        clock,
        MockLearningStorage(),
      );
      final assignment = await lecturer.save(
        LearningItem(
          id: '',
          classId: 'cl-if501',
          kind: LearningKind.assignment,
          meeting: 1,
          title: 'Demo',
          body: 'Study',
          updated: now,
          deadline: now.add(const Duration(hours: 4)),
        ),
      );
      await learner.submit(
        assignment,
        const LearningAttachment('demo.pdf', 100),
      );
      await lecturer.grade(
        assignment,
        (await lecturer.roster(
          assignment,
        )).singleWhere((r) => r.submission != null).id,
        85,
        'Great',
      );
      final teacherAttendance = MockAttendanceRepository(
        db,
        teacher,
        UserRole.lecturer,
        clock,
        db.attendanceQr,
      );
      final studentAttendance = MockAttendanceRepository(
        db,
        student,
        UserRole.student,
        clock,
        db.attendanceQr,
      );
      const point = Coordinates(-6.2, 106.8);
      final session = teacherAttendance.open('cl-if501', 1, 15, point, 100);
      studentAttendance.attend(
        session.id,
        teacherAttendance.displayToken(session.id),
        point,
        simulated: true,
      );
      final pay = MockPaymentRepository(
        db,
        student,
        MockPaymentGateway(),
        clock,
      );
      final txn = await pay.start('bl-5', Method.va);
      pay.simulate(txn.id, PaymentStatus.success);
      expect(
        (await MockDashboardRepository(
          db,
          student,
        ).studentSummary()).billDueInDays,
        isNull,
      );
      final notices = MockNotificationRepository(db, student);
      expect((await notices.list()).map((n) => n.event).toSet(), {
        NoticeEvent.planSubmitted,
        NoticeEvent.learningPublished,
        NoticeEvent.feedback,
        NoticeEvent.attendanceOpened,
        NoticeEvent.attendanceRecorded,
        NoticeEvent.payment,
      });
      expect(
        (await MockNotificationRepository(
          db,
          peer,
        ).list()).map((n) => n.event).toSet(),
        {NoticeEvent.learningPublished, NoticeEvent.attendanceOpened},
      );
      expect(await MockNotificationRepository(db, teacher).unread(), 0);
      expect(learner.submission(assignment)?.feedback, 'Great');
      expect(
        teacherAttendance.reports('cl-if501').single.present,
        hasLength(1),
      );
    },
  );

  testWidgets('session changes replace inbox and block direct URLs', (
    tester,
  ) async {
    final db = MockDatabase();
    db.notify(
      'pr-student',
      NoticeKind.academic,
      NoticeEvent.gradesPublished,
      'cl-if501',
      '/grades',
      'Student private',
      db.now,
    );
    db.notify(
      'pr-lecturer',
      NoticeKind.academic,
      NoticeEvent.gradesPublished,
      'cl-if501',
      '/grades',
      'Lecturer private',
      db.now,
    );
    final container = ProviderContainer(
      overrides: [
        mockDatabaseProvider.overrideWithValue(db),
        authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
        campusServicesDemo.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    final session = container.read(sessionProvider.notifier);
    Future<void> login(UserRole role) async {
      session.signOut();
      await session.signIn(
        MockDatabase.accounts[role]!,
        MockDatabase.demoPassword,
      );
    }

    await login(UserRole.student);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, child) => MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: NotificationPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Student private'), findsOneWidget);
    await login(UserRole.lecturer);
    await tester.pumpAndSettle();
    expect(find.textContaining('Student private'), findsNothing);
    expect(find.textContaining('Lecturer private'), findsOneWidget);
    expect(guard(UserRole.lecturer, '/finance'), '/unauthorized');
    expect(guard(UserRole.student, '/classes'), '/unauthorized');
    await login(UserRole.admin);
    await tester.pumpAndSettle();
    expect(find.textContaining('Lecturer private'), findsNothing);
    session.signOut();
    expect(guard(null, '/notifications'), '/login');
    expect(container.read(currentProfileProvider), isNull);
  });
}
