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
    required this.ongoing,
    required this.classTime,
    required this.roomCode,
    required this.materialTitle,
    required this.materialInfo,
  });
  final String fullName, studyProgram, classTime, roomCode;
  final String? courseName, materialTitle;
  final String materialInfo;
  final bool ongoing;
  final int semester, creditsEarned, creditsRequired;
  final int? billDueInDays;
  final double gpa;
}
