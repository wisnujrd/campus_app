import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/admin/models/admin_models.dart';
import 'package:campus_app/features/admin/pages/admin_page.dart';
import 'package:campus_app/features/admin/providers/admin_provider.dart';
import 'package:campus_app/features/admin/repositories/admin_repository.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/profile/providers/academic_profile_provider.dart';
import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/services/payment_gateway.dart';
import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/repositories/notification_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockDatabase db;
  late MockAdminRepository admin;
  DateTime now() => DateTime.utc(2026, 12, 16, 9);
  setUp(() {
    db = MockDatabase();
    admin = MockAdminRepository(db, 'pr-admin', now);
  });
  test('admin repository and routes deny students and lecturers', () {
    for (final (id, role) in [
      ('pr-student', UserRole.student),
      ('pr-lecturer', UserRole.lecturer),
    ]) {
      final forbidden = MockAdminRepository(db, id, now);
      expect(forbidden.users, throwsA(AdminIssue.access));
      expect(
        () => forbidden.decide('x', 'approved', ''),
        throwsA(AdminIssue.access),
      );
      expect(
        () => forbidden.announce('X', 'Y', UserRole.student),
        throwsA(AdminIssue.access),
      );
      expect(guard(role, '/admin/users'), '/unauthorized');
      expect(guard(role, '/admin/plans'), '/unauthorized');
    }
  });

  test(
    'new accounts preserve unique identifiers and deactivate without deleting relations',
    () async {
      final auth = MockAuthRepository(db);
      admin.saveUser(
        student: true,
        name: 'Demo Student',
        email: 'new@example.invalid',
        identifier: 'NIM-002',
        program: 'sp-if',
        year: 2026,
      );
      admin.saveUser(
        student: false,
        name: 'Demo Lecturer',
        email: 'teacher@example.invalid',
        identifier: 'NIDN-002',
        program: 'sp-if',
      );
      final account = await auth.signIn(
        'new@example.invalid',
        MockDatabase.demoPassword,
      );
      expect(account.role, UserRole.student);
      admin.saveMaster((
        kind: MasterKind.program,
        id: 'sp-if',
        name: 'Program Demo Updated',
        parent: 'fac-demo',
      ));
      expect(
        academicProfile(db, account.profileId, UserRole.student)?.program,
        'Program Demo Updated',
      );
      expect(
        (await auth.signIn(
          'teacher@example.invalid',
          MockDatabase.demoPassword,
        )).role,
        UserRole.lecturer,
      );
      expect(
        () => admin.saveUser(
          student: true,
          name: 'R',
          email: 'other@example.invalid',
          identifier: 'NIM-002',
          program: 'sp-if',
        ),
        throwsA(AdminIssue.duplicate),
      );
      expect(
        () => admin.saveUser(
          student: false,
          name: 'R',
          email: 'new@example.invalid',
          identifier: 'DIFFERENT',
          program: 'sp-if',
        ),
        throwsA(AdminIssue.duplicate),
      );
      final student = admin.users().singleWhere(
        (u) => u.profile == account.profileId,
      );
      admin.setActive(student.profile, false);
      await expectLater(
        auth.signIn(student.email, MockDatabase.demoPassword),
        throwsA(isA<AuthFailure>()),
      );
      expect(db.studyPlans.any((p) => p.studentId == student.id), isTrue);
      expect(admin.audit().first.entity, student.profile);
    },
  );

  test('master relations, room conflicts, lecturer assignment and removal', () {
    expect(
      () => admin.saveMaster((
        kind: MasterKind.program,
        id: 'bad',
        name: 'Bad',
        parent: 'unknown',
      )),
      throwsA(AdminIssue.invalid),
    );
    admin.saveMaster((
      kind: MasterKind.room,
      id: 'R-1',
      name: 'R-1',
      parent: null,
    ));
    admin.saveCourse(null, 'UX101', 'UX Design', 3);
    final course = admin.courses().singleWhere((c) => c.code == 'UX101');
    admin.saveMaster((
      kind: MasterKind.curriculum,
      id: 'curriculum-demo',
      name: 'Curriculum demo',
      parent: 'sp-if',
    ));
    admin.setCurriculumCourses('curriculum-demo', {course.id});
    expect(admin.curriculumCourses('curriculum-demo'), {course.id});
    AdminClassInput input(
      String section,
      String room,
      String start,
      String end,
    ) => (
      id: '',
      course: course.id,
      semester: 'sm-5',
      section: section,
      lecturer: 'lc-1',
      room: room,
      day: 1,
      start: start,
      end: end,
      capacity: 20,
      required: true,
      prerequisite: null,
    );
    expect(
      () => admin.saveClass(input('A', 'R-1', '08:15', '09:00')),
      throwsA(AdminIssue.duplicate),
    );
    admin.saveClass(input('A', 'R-1', '10:30', '12:00'));
    final c = admin.classes().singleWhere((c) => c.courseId == course.id);
    expect(
      db.classLecturers.any((a) => a.classId == c.id && a.lecturerId == 'lc-1'),
      isTrue,
    );
    expect(() => admin.removeCourse(course.id), throwsA(AdminIssue.inUse));
    expect(() => admin.removeClass('cl-if501'), throwsA(AdminIssue.inUse));
    admin.removeClass(c.id);
    expect(() => admin.removeCourse(course.id), throwsA(AdminIssue.inUse));
    admin.setCurriculumCourses('curriculum-demo', {});
    admin.removeCourse(course.id);
    expect(admin.courses().any((c) => c.code == 'UX101'), isFalse);
  });

  test(
    'bill changes are protected after checkout and admin notices are targeted',
    () async {
      final b = db.bills.first;
      admin.saveBill(
        id: b.id,
        student: b.studentId,
        term: b.semesterId,
        amount: 6000000,
        due: b.dueDate,
      );
      final payment = MockPaymentRepository(
        db,
        'pr-student',
        MockPaymentGateway(),
        now,
      );
      final txn = await payment.start(b.id, Method.va);
      expect(txn.amount, 6000000);
      expect(
        () => admin.saveBill(
          id: b.id,
          student: b.studentId,
          term: b.semesterId,
          amount: 1,
          due: b.dueDate,
        ),
        throwsA(AdminIssue.inUse),
      );
      expect(admin.transactions(b.id).single.status, PaymentStatus.pending);
      admin.announce('Class notice', 'For lecturers only', UserRole.lecturer);
      expect(
        (await MockNotificationRepository(
          db,
          'pr-lecturer',
        ).list()).single.event,
        NoticeEvent.adminAnnouncement,
      );
      expect(await MockNotificationRepository(db, 'pr-student').unread(), 0);
    },
  );

  test(
    'revision and rejection require a note and never create enrollments',
    () async {
      final repo = MockAcademicRepository(db, 'pr-student');
      await repo.setPlanned('cl-if605', true);
      await repo.submitPlan();
      final plan = admin.plans().firstWhere((p) => p.status == 'submitted');
      expect(
        () => admin.decide(plan.id, 'revision_required', ''),
        throwsA(AdminIssue.invalid),
      );
      admin.decide(plan.id, 'revision_required', 'Please adjust');
      expect((await repo.load()).planNote, 'Please adjust');
      await repo.submitPlan();
      admin.decide(plan.id, 'rejected', 'Incomplete');
      expect((await repo.load()).planStatus, 'rejected');
      expect(db.roster('cl-if605'), isEmpty);
    },
  );

  testWidgets(
    'admin UI approves submitted plan and updates shared enrollment',
    (tester) async {
      final student = MockAcademicRepository(db, 'pr-student');
      await student.setPlanned('cl-if605', true);
      await student.submitPlan();
      final plan = admin.plans().firstWhere((p) => p.status == 'submitted');
      expect(
        (await MockNotificationRepository(db, 'pr-admin').list()).single.event,
        NoticeEvent.planSubmitted,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [adminRepositoryProvider.overrideWithValue(admin)],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: AdminPage(section: 'plans', reference: plan.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final finder = find.widgetWithText(OutlinedButton, 'Approved');
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect((await student.load()).planStatus, 'approved');
      expect(db.roster('cl-if605'), hasLength(1));
      expect(db.classInfoOf('cl-if605').filled, 11);
      expect(
        () => admin.decide(plan.id, 'approved', ''),
        throwsA(AdminIssue.transition),
      );
      expect(db.roster('cl-if605'), hasLength(1));
      admin.activateSemester('sm-6');
      expect((await student.load()).enrolled.single.classId, 'cl-if605');
      expect(
        (await MockNotificationRepository(
          db,
          'pr-student',
        ).list()).any((n) => n.event == NoticeEvent.planDecision),
        isTrue,
      );
    },
  );
}
