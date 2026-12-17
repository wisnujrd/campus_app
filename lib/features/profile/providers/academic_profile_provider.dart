import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';

typedef AcademicProfile = ({
  String identifier,
  String? program,
  int? cohort,
  int? semester,
  List<String> classes,
});

AcademicProfile? academicProfile(
  MockDatabase db,
  String profile,
  UserRole role,
) {
  switch (role) {
    case UserRole.student:
      final student = db.students
          .where((s) => s.profileId == profile)
          .firstOrNull;
      if (student == null) return null;
      return (
        identifier: student.nim,
        program: db.programNameOf(student.studyProgramId),
        cohort: student.entryYear,
        semester: db.studyPlans
            .where((p) => p.studentId == student.id && p.status == 'approved')
            .map((p) => p.semesterId)
            .toSet()
            .length,
        classes: const <String>[],
      );
    case UserRole.lecturer:
      final lecturer = db.lecturers
          .where((l) => l.profileId == profile)
          .firstOrNull;
      if (lecturer == null) return null;
      final ids = db.classLecturers
          .where((a) => a.lecturerId == lecturer.id)
          .map((a) => a.classId)
          .toSet();
      return (
        identifier: lecturer.nidn,
        program: db.programNameOf(lecturer.studyProgramId),
        cohort: null,
        semester: null,
        classes: [
          for (final c in db.classes.where((c) => ids.contains(c.id)))
            '${db.courses.singleWhere((course) => course.id == c.courseId).name} · ${c.classCode}',
        ],
      );
    case UserRole.admin:
      return null;
  }
}

final academicProfileProvider = Provider<AcademicProfile?>((ref) {
  final role = ref.watch(sessionProvider);
  final profile = ref.watch(currentProfileProvider);
  if (role == null || profile == null) return null;
  if (ref.watch(supabaseClientProvider) != null) {
    final identity = ref.read(sessionProvider.notifier).identity;
    final identifier = identity?.identifier;
    if (identity == null || identifier == null) return null;
    return (
      identifier: identifier,
      program: identity.program,
      cohort: identity.cohort,
      semester: null,
      classes: const <String>[],
    );
  }
  return academicProfile(ref.watch(mockDatabaseProvider), profile.id, role);
});
