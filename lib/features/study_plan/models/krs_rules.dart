import '../../academic/models/academic_models.dart';

enum KrsIssue { full, prerequisite, conflict, credits }

/// Demo rules for adding [c] to the classes already [chosen].
KrsIssue? krsIssue(
  ClassInfo c,
  Iterable<ClassInfo> chosen,
  Set<String> passed,
  int maxCredits,
) {
  if (c.filled >= c.capacity) return KrsIssue.full;
  final requirements = c.prerequisites.isEmpty
      ? [if (c.prerequisite != null) c.prerequisite!]
      : c.prerequisites;
  if (requirements.any((code) => !passed.contains(code))) {
    return KrsIssue.prerequisite;
  }
  if (chosen.any((o) =>
      o.day == c.day &&
      c.start.compareTo(o.end) < 0 &&
      o.start.compareTo(c.end) < 0)) {
    return KrsIssue.conflict;
  }
  final total = chosen.fold(c.credits, (sum, o) => sum + o.credits);
  return total > maxCredits ? KrsIssue.credits : null;
}
