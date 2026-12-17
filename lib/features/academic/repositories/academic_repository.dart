import '../../notifications/models/campus_notice.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../study_plan/models/krs_rules.dart';
import '../models/academic_models.dart';

abstract interface class AcademicRepository {
  Future<AcademicData> load();
  Future<void> setPlanned(String classId, bool planned);
  Future<void> submitPlan();
}

extension MockClassLookup on MockDatabase {
  Course _course(String classId) {
    final id = classes.firstWhere((c) => c.id == classId).courseId;
    return courses.firstWhere((c) => c.id == id);
  }

  ClassInfo classInfoOf(String classId) {
    final course = _course(classId);
    final time = schedules.firstWhere((s) => s.classId == classId);
    final info = classInfo[classId]!;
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
      filled: info.reservedSeats + roster(classId).length,
      isRequired: info.isRequired,
      prerequisite: info.prerequisite,
    );
  }
}

class MockAcademicRepository implements AcademicRepository {
  MockAcademicRepository(this.db, this.profileId);
  final MockDatabase db;
  final String profileId;

  String get _studentId =>
      db.students.singleWhere((s) => s.profileId == profileId).id;
  StudyPlan get _plan => db.studyPlans.singleWhere(
    (p) =>
        p.studentId == _studentId && p.semesterId == MockDatabase.krsSemesterId,
  );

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
    final planId = db.studyPlanItems
        .firstWhere((i) => i.id == itemId)
        .studyPlanId;
    return db.studyPlans.firstWhere((p) => p.id == planId).studentId ==
        _studentId;
  }

  @override
  Future<AcademicData> load() async => _snapshot();

  AcademicData _snapshot() {
    final grades = [
      for (final g in db.finalGrades.where((g) => _mine(g.enrollmentId)))
        () {
          final classId = _classOf(g.enrollmentId);
          final course = db._course(classId);
          final semesterId = db.classes
              .firstWhere((c) => c.id == classId)
              .semesterId;
          return GradeRow(
            course.code,
            course.name,
            course.credits,
            int.parse(semesterId.split('-').last),
            g.finalScore,
            g.gradePoint,
          );
        }(),
    ];
    return AcademicData(
      now: db.now,
      grades: grades,
      enrolled: [
        for (final e in db.enrollments.where((e) => _mine(e.id)))
          if (db.classes.any(
            (c) =>
                c.id == _classOf(e.id) &&
                c.semesterId == db.currentSemesterId &&
                db.classInfo.containsKey(c.id),
          ))
            db.classInfoOf(_classOf(e.id)),
      ],
      offered: [
        for (final c in db.classes)
          if (!db.plannedMeetings.any((m) => m.classId == c.id) || db.classLecturers.any((a) => a.classId == c.id))
          if (c.semesterId == MockDatabase.krsSemesterId) db.classInfoOf(c.id),
      ],
      plannedIds: {
        for (final i in db.studyPlanItems)
          if (i.studyPlanId == _plan.id) i.classId,
      },
      planStatus: _plan.status,
      planNote:
          db.adminAudit.reversed
              .where(
                (e) =>
                    e.entity == _plan.id && e.action == 'krs.${_plan.status}',
              )
              .firstOrNull
              ?.note ??
          '',
      planSemesterId: _plan.semesterId,
      history: [
        for (final p in db.studyPlans.where((p) => p.studentId == _studentId))
          (semesterId: p.semesterId, status: p.status),
      ],
      maxCredits: MockDatabase.maxCredits,
    );
  }

  /// Rechecks the current term before an authorized administrative decision.
  void validateCurrentPlan() {
    final plan = _plan;
    _validate(
      _snapshot(),
      db.studyPlanItems
          .where((i) => i.studyPlanId == plan.id)
          .map((i) => i.classId),
    );
  }

  bool get _editable =>
      _plan.status == 'draft' || _plan.status == 'revision_required';

  void _validate(AcademicData data, Iterable<String> ids) {
    final chosen = <ClassInfo>[];
    for (final id in ids) {
      final course = data.offered.where((c) => c.classId == id).firstOrNull;
      if (course == null || chosen.any((c) => c.code == course.code)) {
        throw ArgumentError('Invalid or duplicate course');
      }
      final issue = krsIssue(course, chosen, data.passedCodes, data.maxCredits);
      if (issue != null) throw StateError(issue.name);
      chosen.add(course);
    }
    if (chosen.isEmpty) throw StateError('Empty study plan');
  }

  @override
  Future<void> setPlanned(String classId, bool planned) async {
    if (!_editable) return;
    final planId = _plan.id;
    if (!planned) {
      db.studyPlanItems.removeWhere(
        (i) => i.studyPlanId == planId && i.classId == classId,
      );
      return;
    }
    final data = _snapshot();
    if (data.plannedIds.contains(classId)) return;
    _validate(data, [...data.plannedIds, classId]);
    db.studyPlanItems.add(
      StudyPlanItem('it-$planId-$classId', planId, classId),
    );
  }

  @override
  Future<void> submitPlan() async {
    if (!_editable) return;
    final plan = _plan;
    _validate(
      _snapshot(),
      db.studyPlanItems
          .where((i) => i.studyPlanId == plan.id)
          .map((i) => i.classId),
    );
    db.studyPlans[db.studyPlans.indexOf(plan)] = StudyPlan(
      plan.id,
      plan.studentId,
      plan.semesterId,
      'submitted',
    );
    db.notify(
      profileId,
      NoticeKind.academic,
      NoticeEvent.planSubmitted,
      plan.id,
      '/study-plan',
      plan.semesterId,
      DateTime.now(),
    );
    for (final admin in db.userRoles.entries.where(
      (e) => e.value.name == 'admin',
    )) {
      db.notify(
        admin.key,
        NoticeKind.academic,
        NoticeEvent.planSubmitted,
        plan.id,
        '/admin/plans',
        plan.semesterId,
        DateTime.now(),
      );
    }
  }
}
