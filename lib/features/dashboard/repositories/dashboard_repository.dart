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
    final plans =
        db.studyPlans.where((p) => p.studentId == student.id).toList();
    final planIds = plans.map((p) => p.id).toSet();

    var credits = 0;
    var points = 0.0;
    for (final grade in db.finalGrades) {
      final enrollment =
          db.enrollments.firstWhere((e) => e.id == grade.enrollmentId);
      final item = db.studyPlanItems
          .firstWhere((i) => i.id == enrollment.studyPlanItemId);
      if (!planIds.contains(item.studyPlanId)) continue;
      final courseClass = db.classes.firstWhere((c) => c.id == item.classId);
      final course =
          db.courses.firstWhere((c) => c.id == courseClass.courseId);
      credits += course.credits;
      points += grade.gradePoint * course.credits;
    }

    final enrolled = db.enrollments
        .map((e) => db.studyPlanItems
            .firstWhere((i) => i.id == e.studyPlanItemId)
            .classId)
        .toSet();
    final schedule = db.schedules.firstWhere(
        (s) => s.dayOfWeek == db.now.weekday && enrolled.contains(s.classId));
    final courseClass = db.classes.firstWhere((c) => c.id == schedule.classId);
    final course = db.courses.firstWhere((c) => c.id == courseClass.courseId);
    final bill = db.bills.firstWhere(
        (b) => b.studentId == student.id && b.status == 'unpaid');
    final today = DateTime(db.now.year, db.now.month, db.now.day);

    return StudentSummary(
      fullName: profile.fullName,
      studyProgram: MockDatabase.studyProgramName,
      semester: plans.where((p) => p.status == 'approved').length,
      gpa: credits == 0 ? 0 : points / credits,
      creditsEarned: credits,
      creditsRequired: MockDatabase.requiredCredits,
      billDueInDays: bill.dueDate.difference(today).inDays,
      courseName: course.name,
      classTime: '${schedule.startTime} - ${schedule.endTime}',
      roomCode: schedule.roomCode,
      materialTitle: 'Pertemuan 7: State Management Flutter',
      materialInfo: 'PDF',
    );
  }
}
