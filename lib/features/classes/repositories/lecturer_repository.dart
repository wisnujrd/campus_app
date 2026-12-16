import '../../notifications/models/campus_notice.dart';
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

  Lecturer get _lecturer {
    final lecturer = db.lecturers
        .where((l) => l.profileId == profileId)
        .firstOrNull;
    if (lecturer == null) throw GradeFailure(GradeIssue.unauthorized);
    return lecturer;
  }

  Set<String> get _assigned {
    final lecturer = _lecturer;
    return db.classLecturers
        .where((c) => c.lecturerId == lecturer.id)
        .map((c) => c.classId)
        .toSet();
  }

  void _requireEditable(String classId) {
    if (!_assigned.contains(classId)) {
      throw GradeFailure(GradeIssue.unauthorized);
    }
    if (_published(classId)) throw GradeFailure(GradeIssue.locked);
  }

  bool _published(String classId) {
    final ids = db.roster(classId).map((e) => e.id).toSet();
    return db.finalGrades.any((g) => ids.contains(g.enrollmentId));
  }

  TeachingClass _readClass(String id) {
    final roster = db.roster(id);
    final students = roster.map((e) => e.id).toSet();
    final components = _components(id);
    final keys = components.map((c) => c.id).toSet();
    return TeachingClass(
      info: db.classInfoOf(id),
      students: roster.map(_row).toList(),
      components: components,
      scores: {
        for (final g in db.grades)
          if (students.contains(g.enrollmentId) && keys.contains(g.componentId))
            '${g.enrollmentId}|${g.componentId}': g.score,
      },
      published: _published(id),
    );
  }

  StudentRow _row(ClassEnrollment e) {
    final item = db.studyPlanItems.firstWhere((i) => i.id == e.studyPlanItemId);
    final plan = db.studyPlans.firstWhere((p) => p.id == item.studyPlanId);
    final student = db.students.firstWhere((s) => s.id == plan.studentId);
    final profile = db.profiles.firstWhere((p) => p.id == student.profileId);
    return StudentRow(e.id, profile.fullName, student.nim);
  }

  List<GradeComponent> _components(String classId) =>
      db.gradeComponents.where((c) => c.classId == classId).toList();

  @override
  Future<LecturerData> load() async {
    final lecturer = _lecturer;
    final profile = db.profiles.firstWhere((p) => p.id == profileId);
    return LecturerData(
      name: profile.fullName,
      nidn: lecturer.nidn,
      now: db.now,
      classes: _assigned.map(_readClass).toList(),
      activeClassIds: db.classes
          .where((c) => c.semesterId == db.currentSemesterId)
          .map((c) => c.id)
          .toSet(),
    );
  }

  @override
  Future<void> saveWeights(String classId, Map<String, int> weights) async {
    _requireEditable(classId);
    final components = _components(classId);
    if (weights.length != components.length ||
        components.any((c) => !weights.containsKey(c.id))) {
      throw GradeFailure(GradeIssue.weightTotal);
    }
    if (weights.values.any((w) => w <= 0) ||
        weights.values.fold(0, (a, b) => a + b) != 100) {
      throw GradeFailure(GradeIssue.weightTotal);
    }
    for (final entry in weights.entries) {
      final i = db.gradeComponents.indexWhere((c) => c.id == entry.key);
      final c = db.gradeComponents[i];
      db.gradeComponents[i] = GradeComponent(
        c.id,
        c.classId,
        c.name,
        entry.value,
      );
    }
  }

  @override
  Future<void> setScore(
    String enrollmentId,
    String componentId,
    double score,
  ) async {
    final component = db.gradeComponents
        .where((c) => c.id == componentId)
        .firstOrNull;
    if (component == null) throw GradeFailure(GradeIssue.unauthorized);
    _requireEditable(component.classId);
    if (!db.roster(component.classId).any((e) => e.id == enrollmentId)) {
      throw GradeFailure(GradeIssue.unauthorized);
    }
    if (!score.isFinite || score < 0 || score > 100) {
      throw GradeFailure(GradeIssue.scoreRange);
    }
    db.grades.removeWhere(
      (g) => g.enrollmentId == enrollmentId && g.componentId == componentId,
    );
    db.grades.add(Grade(enrollmentId, componentId, score));
  }

  @override
  Future<void> publish(String classId) async {
    _requireEditable(classId);
    final components = _components(classId);
    if (components.fold(0, (sum, c) => sum + c.weight) != 100) {
      throw GradeFailure(GradeIssue.weightTotal);
    }
    final results = <FinalGrade>[];
    final roster = db.roster(classId);
    if (roster.isEmpty) throw GradeFailure(GradeIssue.incomplete);
    for (final e in roster) {
      var total = 0.0;
      for (final c in components) {
        final matches = db.grades.where(
          (g) => g.enrollmentId == e.id && g.componentId == c.id,
        );
        if (matches.isEmpty) throw GradeFailure(GradeIssue.incomplete);
        final score = matches.first.score;
        if (!score.isFinite || score < 0 || score > 100) {
          throw GradeFailure(GradeIssue.scoreRange);
        }
        total += score * c.weight / 100;
      }
      results.add(FinalGrade(e.id, total));
    }
    db.finalGrades.addAll(results);
    for (final grade in results) {
      db.notify(
        db.enrollmentProfile(grade.enrollmentId),
        NoticeKind.academic,
        NoticeEvent.gradesPublished,
        classId,
        '/grades',
        classId,
        DateTime.now(),
      );
    }
  }
}
