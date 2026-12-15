import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockDatabase db;
  late MockAcademicRepository first, second;
  setUp(() {
    db = MockDatabase();
    first = MockAcademicRepository(db, 'pr-student');
    second = MockAcademicRepository(db, 'pr-st2');
  });
  test('same semester and class remain isolated across profiles', () async {
    await second.setPlanned('cl-if605', true);
    expect((await first.load()).plannedIds, isEmpty);
    await first.setPlanned('cl-if605', true);
    expect(
      db.studyPlanItems.map((i) => i.id).toSet(),
      hasLength(db.studyPlanItems.length),
    );
    await first.setPlanned('cl-if605', false);
    await second.submitPlan();
    expect((await first.load()).planStatus, 'draft');
    final data = await second.load();
    expect(data.plannedIds, {'cl-if605'});
    expect(data.grades, isEmpty);
    expect(data.enrolled.single.code, 'IF501');
    expect(data.history, hasLength(2));
    await expectLater(second.setPlanned('cl-if601', true), completes);
    expect((await second.load()).plannedIds, {'cl-if605'});
    await expectLater(
      MockAcademicRepository(db, 'pr-lecturer').load(),
      throwsStateError,
    );
  });
  test('repository rejects invalid selections and empty submission', () async {
    await expectLater(first.submitPlan(), throwsStateError);
    await expectLater(first.setPlanned('cl-if501', true), throwsArgumentError);
    await first.setPlanned('cl-if601', true);
    for (final id in ['602', '603', '604']) {
      await expectLater(first.setPlanned('cl-if$id', true), throwsStateError);
    }
    await first.setPlanned('cl-if605', true);
    await first.setPlanned('cl-if606', true);
    await expectLater(first.setPlanned('cl-if607', true), throwsStateError);
    expect((await first.load()).plannedIds, hasLength(3));
  });
  test('only passing final grades qualify, including at submission', () async {
    await expectLater(second.setPlanned('cl-if601', true), throwsStateError);
    final i = db.finalGrades.indexWhere((g) => g.enrollmentId == 'en-if402');
    db.finalGrades[i] = const FinalGrade('en-if402', 60);
    await first.setPlanned('cl-if601', true);
    db.finalGrades[i] = const FinalGrade('en-if402', 59);
    await expectLater(first.submitPlan(), throwsStateError);
    expect((await first.load()).planStatus, 'draft');
    await first.setPlanned('cl-if601', false);
    await expectLater(first.setPlanned('cl-if601', true), throwsStateError);
    expect(
      (await MockDashboardRepository(
        db,
        'pr-student',
      ).studentSummary()).creditsEarned,
      93,
    );
  });
  test('dashboard excludes other students and handles empty data', () async {
    db.enrollments.removeWhere((e) => e.id == 'en-if501-st2');
    final d = await MockDashboardRepository(db, 'pr-st2').studentSummary();
    expect(d.courseName, isNull);
    expect(d.billDueInDays, isNull);
    expect(d.materialTitle, isNull);
    expect(d.gpa, 0);
    db.schedules.clear();
    db.bills.clear();
    final summary = await MockDashboardRepository(
      db,
      'pr-student',
    ).studentSummary();
    expect(summary.courseName, isNull);
    expect(summary.billDueInDays, isNull);
  });
}
