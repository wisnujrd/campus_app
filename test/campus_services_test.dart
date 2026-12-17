import 'package:campus_app/features/administration/models/letter.dart';
import 'package:campus_app/features/administration/pages/letter_page.dart';
import 'package:campus_app/features/administration/repositories/letter_repository.dart';
import 'package:campus_app/features/administration/services/letter_document.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/services/payment_gateway.dart';
import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/pages/notification_page.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/features/notifications/repositories/notification_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/providers/mock_database_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  DateTime now() => DateTime.utc(2026, 12, 16);
  MockLetterRepository letters(MockDatabase db, String profile) =>
      MockLetterRepository(
        db,
        profile,
        now,
        MockLearningStorage(),
        DemoLetterDocument(),
      );
  test('letter validation, review, revision and controlled issuance', () async {
    final db = MockDatabase();
    final student = letters(db, 'pr-student');
    final admin = letters(db, 'pr-admin');
    final stranger = letters(db, 'pr-lecturer');
    expect(await student.list(), isEmpty);
    await expectLater(
      student.save(LetterType.active, '', 'Office', null),
      throwsA(LetterIssue.invalid),
    );
    final r = await student.save(
      LetterType.active,
      'Scholarship',
      'Office',
      null,
      submit: true,
    );
    expect(await stranger.list(), isEmpty);
    await expectLater(stranger.document(r.id), throwsA(LetterIssue.access));
    await expectLater(
      student.transition(r.id, LetterStatus.approved),
      throwsA(LetterIssue.transition),
    );
    await expectLater(
      admin.transition(r.id, LetterStatus.issued),
      throwsA(LetterIssue.transition),
    );
    await admin.transition(r.id, LetterStatus.review);
    await expectLater(
      admin.transition(r.id, LetterStatus.revision),
      throwsA(LetterIssue.invalid),
    );
    await admin.transition(
      r.id,
      LetterStatus.revision,
      note: 'Clarify recipient',
    );
    await student.save(
      LetterType.active,
      'Scholarship',
      'Office A',
      null,
      id: r.id,
      submit: true,
    );
    await admin.transition(r.id, LetterStatus.review);
    await admin.transition(r.id, LetterStatus.approved);
    await admin.transition(r.id, LetterStatus.issued);
    expect(await student.document(r.id), contains('SIM/'));
    expect((await student.list()).single.steps, hasLength(8));
    final rejected = await student.save(
      LetterType.internship,
      'Placement',
      'Office',
      null,
      submit: true,
    );
    await admin.transition(rejected.id, LetterStatus.review);
    await admin.transition(
      rejected.id,
      LetterStatus.rejected,
      note: 'Incomplete',
    );
    await expectLater(
      student.document(rejected.id),
      throwsA(LetterIssue.transition),
    );
    expect(await MockNotificationRepository(db, 'pr-student').unread(), 10);
    expect(await MockNotificationRepository(db, 'pr-admin').unread(), 3);
  });
  test(
    'payment notice targets owner, deduplicates and protects read state',
    () async {
      final db = MockDatabase();
      final payment = MockPaymentRepository(
        db,
        'pr-student',
        MockPaymentGateway(),
        now,
      );
      final txn = await payment.start('bl-5', Method.va);
      payment.simulate(txn.id, PaymentStatus.success);
      payment.simulate(txn.id, PaymentStatus.success);
      final owner = MockNotificationRepository(db, 'pr-student');
      final other = MockNotificationRepository(db, 'pr-lecturer');
      final notice = (await owner.list()).single;
      expect(notice.event, NoticeEvent.payment);
      expect(await other.unread(), 0);
      expect(await other.mark(notice.id), isFalse);
      expect(await owner.unread(), 1);
      expect(await owner.mark(notice.id), isTrue);
      expect(await owner.mark(notice.id), isFalse);
      await owner.markAll();
      expect(await MockNotificationRepository(db, 'pr-student').unread(), 0);
    },
  );
  testWidgets('student submits a letter using the active profile', (
    tester,
  ) async {
    final db = MockDatabase();
    final container = ProviderContainer(
      overrides: [
        mockDatabaseProvider.overrideWithValue(db),
        campusServicesDemo.overrideWithValue(true),
        campusServicesClock.overrideWithValue(now),
        authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(sessionProvider.notifier)
        .signIn(
          MockDatabase.accounts[UserRole.student]!,
          MockDatabase.demoPassword,
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: LetterPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No letter requests yet.'), findsOneWidget);
    await tester.tap(find.text('Certificate of active enrollment'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Scholarship application',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Admissions office',
    );
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    expect(find.text('Submit this request?'), findsOneWidget);
    await tester.tap(find.text('Submit request').last);
    await tester.pumpAndSettle();
    expect(db.letters.single.name, 'Budi Santoso');
    expect(db.letters.single.status, LetterStatus.submitted);
    expect(find.textContaining(db.letters.single.id), findsWidgets);
  });

  testWidgets('issued letter can be opened from private notifications', (
    tester,
  ) async {
    final db = MockDatabase();
    final student = letters(db, 'pr-student');
    final admin = letters(db, 'pr-admin');
    final r = await student.save(
      LetterType.active,
      'Scholarship',
      'Office',
      null,
      submit: true,
    );
    await admin.transition(r.id, LetterStatus.review);
    await admin.transition(r.id, LetterStatus.approved);
    await admin.transition(r.id, LetterStatus.issued);
    db.notify(
      'pr-student',
      NoticeKind.learning,
      NoticeEvent.learningPublished,
      'deleted',
      '/elearning',
      'Removed item',
      now(),
    );
    final notices = MockNotificationRepository(db, 'pr-student');
    final router = GoRouter(
      initialLocation: '/notifications',
      routes: [
        GoRoute(
          path: '/notifications',
          builder: (_, _) => const Scaffold(body: NotificationPage()),
        ),
        GoRoute(
          path: '/administration',
          builder: (_, state) => Scaffold(
            body: LetterPage(reference: state.uri.queryParameters['ref']),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockDatabaseProvider.overrideWithValue(db),
          letterRepositoryProvider.overrideWithValue(student),
          notificationRepositoryProvider.overrideWithValue(notices),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Removed item'));
    await tester.tap(find.textContaining('Removed item'));
    await tester.pumpAndSettle();
    expect(
      find.text('The referenced item is no longer available.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Issued'));
    await tester.tap(find.text('Issued'));
    await tester.pumpAndSettle();
    expect(find.byType(LetterPage), findsOneWidget);
    await tester.ensureVisible(find.text('View document'));
    await tester.tap(find.text('View document'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO DOCUMENT · NOT AN OFFICIAL LETTER'), findsOneWidget);
    expect(find.textContaining('SIM/K1/'), findsOneWidget);
    expect(await notices.unread(), 3);
  });
}
