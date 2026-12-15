/// Fields mirror the ERD tables, in camelCase.
class Profile {
  const Profile(this.id, this.fullName, this.email);
  final String id, fullName, email;
}

class Student {
  const Student(
    this.id,
    this.profileId,
    this.studyProgramId,
    this.advisorId,
    this.nim,
    this.entryYear,
  );
  final String id, profileId, studyProgramId, advisorId, nim;
  final int entryYear;
}

class Lecturer {
  const Lecturer(this.id, this.profileId, this.studyProgramId, this.nidn);
  final String id, profileId, studyProgramId, nidn;
}

class Course {
  const Course(this.id, this.code, this.name, this.credits);
  final String id, code, name;
  final int credits;
}

class CourseClass {
  const CourseClass(this.id, this.courseId, this.semesterId, this.classCode);
  final String id, courseId, semesterId, classCode;
}

class ClassSchedule {
  const ClassSchedule(
    this.id,
    this.classId,
    this.roomCode,
    this.dayOfWeek,
    this.startTime,
    this.endTime,
  );
  final String id, classId, roomCode, startTime, endTime;
  final int dayOfWeek;
}

class StudyPlan {
  const StudyPlan(this.id, this.studentId, this.semesterId, this.status);
  final String id, studentId, semesterId, status;
}

class StudyPlanItem {
  const StudyPlanItem(this.id, this.studyPlanId, this.classId);
  final String id, studyPlanId, classId;
}

class ClassEnrollment {
  const ClassEnrollment(this.id, this.studyPlanItemId);
  final String id, studyPlanItemId;
}

class FinalGrade {
  const FinalGrade(this.enrollmentId, this.finalScore);
  final String enrollmentId;
  final double finalScore;

  /// Demo grade scale, not an official campus rule.
  static const demoPassScore = 60;
  static bool isPassing(double score) => score >= demoPassScore && score <= 100;
  bool get passed => isPassing(finalScore);

  double get gradePoint => !passed
      ? 0.0
      : finalScore >= 85
      ? 4.0
      : finalScore >= 80
      ? 3.7
      : 3.0;
}

class Bill {
  const Bill(
    this.id,
    this.studentId,
    this.semesterId,
    this.totalAmount,
    this.dueDate,
    this.status,
  );
  final String id, studentId, semesterId, status;
  final int totalAmount;
  final DateTime dueDate;
}

class GradeComponent {
  const GradeComponent(this.id, this.classId, this.name, this.weight);
  final String id, classId, name;
  final int weight;
}

class Grade {
  const Grade(this.enrollmentId, this.componentId, this.score);
  final String enrollmentId, componentId;
  final double score;
}
