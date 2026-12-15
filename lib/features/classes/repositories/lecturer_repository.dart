import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../academic/repositories/academic_repository.dart';
import '../models/lecturer_models.dart';

abstract interface class LecturerRepository {
  Future<LecturerData> load();
  Future<void> saveWeights(String classId, Map<String, int> weights);
  Future<void> setScore(String enrollmentId, String componentId, double score);
  Future<void> publish(String classId);
}

class MockLecturerRepository implements LecturerRepository {
  MockLecturerRepository(this.db, this.profileId);
  final MockDatabase db;
  final String profileId;

  String _classOf(String enrollmentId) {
    final itemId = db.enrollments
        .firstWhere((e) => e.id == enrollmentId)
        .studyPlanItemId;
    return db.studyPlanItems.firstWhere((i) => i.id == itemId).classId;
  }

  List<ClassEnrollment> _enrollments(String classId) =>
      db.enrollments.where((e) => _classOf(e.id) == classId).toList();

  bool _published(String classId) => db.finalGrades
      .any((g) => _classOf(g.enrollmentId) == classId);

  StudentRow _row(ClassEnrollment e) {
    final item =
        db.studyPlanItems.firstWhere((i) => i.id == e.studyPlanItemId);
    final plan = db.studyPlans.firstWhere((p) => p.id == item.studyPlanId);
    final student = db.students.firstWhere((s) => s.id == plan.studentId);
    final profile = db.profiles.firstWhere((p) => p.id == student.profileId);
    return StudentRow(e.id, profile.fullName, student.nim);
  }

  List<GradeComponent> _components(String classId) =>
      db.gradeComponents.where((c) => c.classId == classId).toList();

  @override
  Future<LecturerData> load() async {
    final lecturer = db.lecturers.firstWhere((l) => l.profileId == profileId);
    final profile = db.profiles.firstWhere((p) => p.id == profileId);
    final academic = MockAcademicRepository(db);
    final ids = db.classLecturers
        .where((c) => c.lecturerId == lecturer.id)
        .map((c) => c.classId);
    return LecturerData(
      name: profile.fullName,
      nidn: lecturer.nidn,
      now: db.now,
      classes: [
        for (final id in ids)
          TeachingClass(
            info: academic.classInfoOf(id),
            students: _enrollments(id).map(_row).toList(),
            components: _components(id),
            scores: {
              for (final g in db.grades)
                if (_classOf(g.enrollmentId) == id)
                  '${g.enrollmentId}|${g.componentId}': g.score,
            },
            published: _published(id),
          ),
      ],
    );
  }

  @override
  Future<void> saveWeights(String classId, Map<String, int> weights) async {
    if (_published(classId)) throw GradeFailure(GradeIssue.locked);
    if (weights.values.any((w) => w <= 0) ||
        weights.values.fold(0, (a, b) => a + b) != 100) {
      throw GradeFailure(GradeIssue.weightTotal);
    }
    for (final entry in weights.entries) {
      final i = db.gradeComponents.indexWhere((c) => c.id == entry.key);
      final c = db.gradeComponents[i];
      db.gradeComponents[i] = GradeComponent(c.id, c.classId, c.name, entry.value);
    }
  }

  @override
  Future<void> setScore(
      String enrollmentId, String componentId, double score) async {
    if (_published(_classOf(enrollmentId))) {
      throw GradeFailure(GradeIssue.locked);
    }
    if (score < 0 || score > 100) throw GradeFailure(GradeIssue.scoreRange);
    db.grades.removeWhere((g) =>
        g.enrollmentId == enrollmentId && g.componentId == componentId);
    db.grades.add(Grade(enrollmentId, componentId, score));
  }

  @override
  Future<void> publish(String classId) async {
    if (_published(classId)) throw GradeFailure(GradeIssue.locked);
    final components = _components(classId);
    if (components.fold(0, (sum, c) => sum + c.weight) != 100) {
      throw GradeFailure(GradeIssue.weightTotal);
    }
    final results = <FinalGrade>[];
    for (final e in _enrollments(classId)) {
      var total = 0.0;
      for (final c in components) {
        final matches = db.grades.where(
            (g) => g.enrollmentId == e.id && g.componentId == c.id);
        if (matches.isEmpty) throw GradeFailure(GradeIssue.incomplete);
        total += matches.first.score * c.weight / 100;
      }
      results.add(FinalGrade(e.id, total));
    }
    db.finalGrades.addAll(results);
  }
}
