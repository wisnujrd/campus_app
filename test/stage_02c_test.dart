import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/classes/models/lecturer_models.dart';
import 'package:campus_app/features/classes/repositories/lecturer_repository.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('published grades reach the student', () async {
    final db = MockDatabase();
    final repo = MockLecturerRepository(db, 'pr-lecturer');
    final cls = (await repo.load()).classes.single;
    final id = cls.info.classId;
    expect(cls.students.length, 6);

    await expectLater(
      repo.saveWeights(id, {'gc-1': 50, 'gc-2': 30, 'gc-3': 30}),
      throwsA(isA<GradeFailure>()),
    );
    await expectLater(
      repo.setScore(cls.students.first.enrollmentId, 'gc-3', 120),
      throwsA(isA<GradeFailure>()),
    );
    await expectLater(repo.publish(id), throwsA(isA<GradeFailure>()));

    for (final s in cls.students) {
      await repo.setScore(s.enrollmentId, 'gc-3', 90);
    }
    await repo.publish(id);

    final student = await MockAcademicRepository(db, 'pr-student').load();
    expect(student.grades.length, 33);
    expect(student.grades.any((g) => g.code == 'IF501'), isTrue);
    expect(student.history.length, 6);
    final summary = await MockDashboardRepository(
      db,
      'pr-student',
    ).studentSummary();
    expect(summary.creditsEarned, 99);
    await expectLater(repo.publish(id), throwsA(isA<GradeFailure>()));
  });
}
