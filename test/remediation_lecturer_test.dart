import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/classes/models/lecturer_models.dart';
import 'package:campus_app/features/classes/repositories/lecturer_repository.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockDatabase db;
  late MockLecturerRepository first, second;
  final denied = throwsA(
    isA<GradeFailure>().having(
      (e) => e.issue,
      'issue',
      GradeIssue.unauthorized,
    ),
  );
  setUp(() {
    db = MockDatabase();
    first = MockLecturerRepository(db, 'pr-lecturer');
    second = MockLecturerRepository(db, 'pr-lecturer2');
  });
  test(
    'each lecturer reads only assigned roster, components and scores',
    () async {
      db.grades.add(const Grade('en-if501', 'gc-4', 50));
      final a = (await first.load()).classes.single;
      final b = (await second.load()).classes.single;
      expect(a.info.code, 'IF501');
      expect(b.info.code, 'IF502');
      expect(a.scores, hasLength(12));
      expect(b.scores, isEmpty);
      expect(a.info.filled, 6);
      expect(b.info.filled, 1);
      db.enrollments.removeWhere((e) => e.id == 'en-if501-st2');
      final changed = (await first.load()).classes.single;
      expect(changed.info.filled, 5);
      expect(changed.students, hasLength(changed.info.filled));
      await expectLater(
        MockLecturerRepository(db, 'pr-student').load(),
        denied,
      );
    },
  );
  test('foreign writes, mixed keys and partial weights are atomic', () async {
    final before = [...db.gradeComponents];
    final scores = [...db.grades];
    await expectLater(first.saveWeights('cl-if502', {'gc-4': 100}), denied);
    await expectLater(
      first.saveWeights('cl-if501', {'gc-1': 100}),
      throwsA(isA<GradeFailure>()),
    );
    await expectLater(
      first.saveWeights('cl-if501', {'gc-1': 20, 'gc-2': 30, 'gc-4': 50}),
      throwsA(isA<GradeFailure>()),
    );
    await expectLater(first.setScore('en-if502', 'gc-4', 90), denied);
    await expectLater(first.setScore('en-if502', 'gc-1', 90), denied);
    await expectLater(second.setScore('en-if501', 'gc-1', 90), denied);
    await expectLater(
      first.setScore('en-if501', 'gc-1', double.nan),
      throwsA(isA<GradeFailure>()),
    );
    expect(db.gradeComponents, before);
    expect(db.grades, scores);
  });
  test('only owner publishes, grades remain scoped and locked', () async {
    await second.saveWeights('cl-if502', {'gc-4': 100});
    await second.setScore('en-if502', 'gc-4', 88);
    await expectLater(first.publish('cl-if502'), denied);
    expect(db.finalGrades.any((g) => g.enrollmentId == 'en-if502'), isFalse);
    await second.publish('cl-if502');
    await expectLater(
      second.setScore('en-if502', 'gc-4', 75),
      throwsA(isA<GradeFailure>()),
    );
    final owner = await MockAcademicRepository(db, 'pr-student').load();
    final other = await MockAcademicRepository(db, 'pr-st2').load();
    expect(owner.grades.singleWhere((g) => g.code == 'IF502').score, 88);
    expect(other.grades, isEmpty);
    db.classLecturers.clear();
    expect((await first.load()).classes, isEmpty);
    await expectLater(first.setScore('en-if501', 'gc-1', 80), denied);
  });
}
