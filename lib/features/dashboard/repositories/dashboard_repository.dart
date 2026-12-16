import '../../elearning/models/learning.dart';
import '../../../shared/mock/mock_database.dart';
import '../models/student_summary.dart';

abstract interface class DashboardRepository {
  Future<StudentSummary> studentSummary();
}

class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository(this.db, this.profileId);
  final MockDatabase db;
  final String profileId;

  @override
  Future<StudentSummary> studentSummary() async {
    final profile = db.profiles.firstWhere((p) => p.id == profileId);
    final student = db.students.firstWhere((s) => s.profileId == profileId);
    final plans = db.studyPlans
        .where((p) => p.studentId == student.id)
        .toList();
    final planIds = plans.map((p) => p.id).toSet();

    var credits = 0;
    var earned = 0;
    var points = 0.0;
    for (final grade in db.finalGrades) {
      final enrollment = db.enrollments.firstWhere(
        (e) => e.id == grade.enrollmentId,
      );
      final item = db.studyPlanItems.firstWhere(
        (i) => i.id == enrollment.studyPlanItemId,
      );
      if (!planIds.contains(item.studyPlanId)) continue;
      final courseClass = db.classes.firstWhere((c) => c.id == item.classId);
      final course = db.courses.firstWhere((c) => c.id == courseClass.courseId);
      if (grade.passed) earned += course.credits;
      credits += course.credits;
      points += grade.gradePoint * course.credits;
    }

    final activePlans = plans
        .where(
          (p) => p.semesterId == db.currentSemesterId && p.status == 'approved',
        )
        .map((p) => p.id)
        .toSet();
    final itemIds = db.enrollments.map((e) => e.studyPlanItemId).toSet();
    final enrolled = db.studyPlanItems
        .where(
          (i) => activePlans.contains(i.studyPlanId) && itemIds.contains(i.id),
        )
        .map((i) => i.classId)
        .toSet();
    final clock =
        '${db.now.hour.toString().padLeft(2, '0')}:${db.now.minute.toString().padLeft(2, '0')}';
    final schedules =
        db.schedules
            .where(
              (s) =>
                  s.dayOfWeek == db.now.weekday &&
                  enrolled.contains(s.classId) &&
                  s.endTime.compareTo(clock) > 0,
            )
            .toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final schedule = schedules.firstOrNull;
    final courseClass = db.classes
        .where((c) => c.id == schedule?.classId)
        .firstOrNull;
    final course = db.courses
        .where((c) => c.id == courseClass?.courseId)
        .firstOrNull;
    final bills =
        db.bills
            .where((b) => b.studentId == student.id && b.status == 'unpaid')
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final bill = bills.firstOrNull;
    final today = DateTime(db.now.year, db.now.month, db.now.day);

    final materials =
        db.learningItems
            .where(
              (i) =>
                  i.published &&
                  i.kind == LearningKind.material &&
                  enrolled.contains(i.classId),
            )
            .toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));
    final latest = materials.firstOrNull;
    return StudentSummary(
      fullName: profile.fullName,
      studyProgram:
          db.programNameOf(student.studyProgramId) ?? student.studyProgramId,
      semester: plans.where((p) => p.status == 'approved').length,
      gpa: credits == 0 ? 0 : points / credits,
      creditsEarned: earned,
      creditsRequired: MockDatabase.requiredCredits,
      billDueInDays: bill?.dueDate.difference(today).inDays,
      courseName: course?.name,
      ongoing: schedule != null && schedule.startTime.compareTo(clock) <= 0,
      classTime: schedule == null
          ? ''
          : '${schedule.startTime} - ${schedule.endTime}',
      roomCode: schedule?.roomCode ?? '',
      materialTitle: latest?.title,
      materialInfo: latest?.attachment?.name ?? latest?.url?.host ?? '',
    );
  }
}
