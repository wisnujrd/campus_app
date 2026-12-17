import '../../../shared/models/entities.dart';

class GradeRow {
  const GradeRow(
    this.code,
    this.name,
    this.credits,
    this.semester,
    this.score,
    this.point, {
    this.publishedPass,
    this.semesterLabel,
  });
  final String code, name;
  final int credits, semester;
  final double score, point;
  final bool? publishedPass;
  final String? semesterLabel;
  bool get passed => publishedPass ?? FinalGrade.isPassing(score);
  String get letter => !passed
      ? 'E'
      : point >= 4
      ? 'A'
      : (point >= 3.7 ? 'A-' : 'B');
}

double gpaOf(Iterable<GradeRow> rows) {
  final credits = rows.fold(0, (sum, r) => sum + r.credits);
  if (credits == 0) return 0;
  return rows.fold(0.0, (sum, r) => sum + r.point * r.credits) / credits;
}

class ClassInfo {
  const ClassInfo({
    required this.classId,
    required this.code,
    required this.name,
    required this.credits,
    required this.day,
    required this.start,
    required this.end,
    required this.room,
    required this.lecturer,
    required this.capacity,
    required this.filled,
    required this.isRequired,
    this.prerequisite,
    this.prerequisites = const [],
  });
  final String classId, code, name, start, end, room, lecturer;
  final int credits, day, capacity, filled;
  final bool isRequired;
  final String? prerequisite;
  final List<String> prerequisites;
}

class AcademicData {
  const AcademicData({
    required this.now,
    required this.grades,
    required this.enrolled,
    required this.offered,
    required this.plannedIds,
    required this.planStatus,
    this.planNote = '',
    required this.planSemesterId,
    required this.history,
    required this.maxCredits,
  });
  final DateTime now;
  final List<GradeRow> grades;
  final List<ClassInfo> enrolled, offered;
  final Set<String> plannedIds;
  final String planStatus, planSemesterId, planNote;
  final List<({String semesterId, String status})> history;
  final int maxCredits;
  Set<String> get passedCodes =>
      grades.where((g) => g.passed).map((g) => g.code).toSet();
}
