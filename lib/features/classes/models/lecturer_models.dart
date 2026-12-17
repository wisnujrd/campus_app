import '../../../shared/models/entities.dart';
import '../../academic/models/academic_models.dart';

enum GradeIssue { unauthorized, weightTotal, scoreRange, incomplete, locked }

class GradeFailure implements Exception {
  GradeFailure(this.issue);
  final GradeIssue issue;
}

class StudentRow {
  const StudentRow(this.enrollmentId, this.name, this.nim);
  final String enrollmentId, name, nim;
}

class TeachingClass {
  const TeachingClass({
    required this.info,
    required this.students,
    required this.components,
    required this.scores,
    required this.published,
    this.schedules = const [],
  });
  final ClassInfo info;
  final List<ClassInfo> schedules;
  final List<StudentRow> students;
  final List<GradeComponent> components;
  final Map<String, double> scores;
  final bool published;

  double? score(String enrollmentId, String componentId) =>
      scores['$enrollmentId|$componentId'];

  int get weightTotal => components.fold(0, (sum, c) => sum + c.weight);

  /// Weighted final score, or null while any component is missing.
  double? finalScoreOf(String enrollmentId) {
    if (components.isEmpty) return null;
    var total = 0.0;
    for (final c in components) {
      final s = score(enrollmentId, c.id);
      if (s == null) return null;
      total += s * c.weight / 100;
    }
    return total;
  }
}

class LecturerData {
  const LecturerData({
    required this.name,
    required this.nidn,
    required this.now,
    required this.classes,
    required this.activeClassIds,
  });
  final String name, nidn;
  final DateTime now;
  final List<TeachingClass> classes;
  final Set<String> activeClassIds;
  Iterable<TeachingClass> get activeClasses =>
      classes.where((c) => activeClassIds.contains(c.info.classId));
  int get studentCount => classes.fold(0, (sum, c) => sum + c.students.length);
}
