import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../models/academic_models.dart';

abstract interface class AcademicRepository {
  Future<AcademicData> load();
  Future<void> setPlanned(String classId, bool planned);
  Future<void> submitPlan();
}

/// Demo data belongs to the single mock student.
class MockAcademicRepository implements AcademicRepository {
  MockAcademicRepository(this.db);
  final MockDatabase db;

  StudyPlan get _plan => db.studyPlans
      .firstWhere((p) => p.semesterId == MockDatabase.krsSemesterId);

  Course _course(String classId) {
    final id = db.classes.firstWhere((c) => c.id == classId).courseId;
    return db.courses.firstWhere((c) => c.id == id);
  }

  ClassInfo classInfoOf(String classId) {
    final course = _course(classId);
    final time = db.schedules.firstWhere((s) => s.classId == classId);
    final info = db.classInfo[classId]!;
    return ClassInfo(
      classId: classId,
      code: course.code,
      name: course.name,
      credits: course.credits,
      day: time.dayOfWeek,
      start: time.startTime,
      end: time.endTime,
      room: time.roomCode,
      lecturer: info.lecturer,
      capacity: info.capacity,
      filled: info.filled,
      isRequired: info.isRequired,
      prerequisite: info.prerequisite,
    );
  }

  String _classOf(String enrollmentId) {
    final itemId = db.enrollments
        .firstWhere((e) => e.id == enrollmentId)
        .studyPlanItemId;
    return db.studyPlanItems.firstWhere((i) => i.id == itemId).classId;
  }

  bool _mine(String enrollmentId) {
    final itemId = db.enrollments
        .firstWhere((e) => e.id == enrollmentId)
        .studyPlanItemId;
    final planId =
        db.studyPlanItems.firstWhere((i) => i.id == itemId).studyPlanId;
    return db.studyPlans.firstWhere((p) => p.id == planId).studentId == 'st-1';
  }

  @override
  Future<AcademicData> load() async {
    final grades = [
      for (final g in db.finalGrades.where((g) => _mine(g.enrollmentId)))
        () {
          final classId = _classOf(g.enrollmentId);
          final course = _course(classId);
          final semesterId =
              db.classes.firstWhere((c) => c.id == classId).semesterId;
          return GradeRow(course.code, course.name, course.credits,
              int.parse(semesterId.split('-').last), g.finalScore, g.gradePoint);
        }(),
    ];
    return AcademicData(
      now: db.now,
      grades: grades,
      enrolled: [
        for (final e in db.enrollments.where((e) => _mine(e.id)))
          if (db.classInfo.containsKey(_classOf(e.id))) classInfoOf(_classOf(e.id)),
      ],
      offered: [
        for (final c in db.classes)
          if (c.semesterId == MockDatabase.krsSemesterId) classInfoOf(c.id),
      ],
      plannedIds: {
        for (final i in db.studyPlanItems)
          if (i.studyPlanId == _plan.id) i.classId,
      },
      planStatus: _plan.status,
      history: [
        for (final p in db.studyPlans.where((p) => p.studentId == 'st-1'))
          (semesterId: p.semesterId, status: p.status),
      ],
      maxCredits: MockDatabase.maxCredits,
    );
  }

  bool get _editable =>
      _plan.status == 'draft' || _plan.status == 'revision_required';

  @override
  Future<void> setPlanned(String classId, bool planned) async {
    if (!_editable) return;
    db.studyPlanItems.removeWhere(
        (i) => i.studyPlanId == _plan.id && i.classId == classId);
    if (planned) {
      db.studyPlanItems
          .add(StudyPlanItem('it-$classId', _plan.id, classId));
    }
  }

  @override
  Future<void> submitPlan() async {
    if (!_editable) return;
    final plan = _plan;
    db.studyPlans[db.studyPlans.indexOf(plan)] =
        StudyPlan(plan.id, plan.studentId, plan.semesterId, 'submitted');
  }
}
