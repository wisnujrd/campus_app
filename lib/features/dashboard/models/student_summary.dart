class StudentSummary {
  const StudentSummary({
    required this.fullName,
    required this.studyProgram,
    required this.semester,
    required this.gpa,
    required this.creditsEarned,
    required this.creditsRequired,
    required this.billDueInDays,
    required this.courseName,
    required this.classTime,
    required this.roomCode,
    required this.materialTitle,
    required this.materialInfo,
  });
  final String fullName, studyProgram, courseName, classTime, roomCode;
  final String materialTitle, materialInfo;
  final int semester, creditsEarned, creditsRequired, billDueInDays;
  final double gpa;
}
