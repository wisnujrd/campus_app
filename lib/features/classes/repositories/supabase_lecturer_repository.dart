import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/entities.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../../auth/repositories/supabase_auth_repository.dart';
import '../models/lecturer_models.dart';
import 'lecturer_repository.dart';

class SupabaseLecturerRepository implements LecturerRepository {
  SupabaseLecturerRepository(this._client, this._identity);
  final SupabaseClient _client;
  final BackendIdentity? _identity;
  static const _timeout = SupabaseAcademicQueries.timeout;

  @override
  Future<LecturerData> load() async {
    final identity = _identity;
    if (identity == null) throw GradeFailure(GradeIssue.unauthorized);
    final queries = SupabaseAcademicQueries(_client);
    final term = await queries.activeTerm();
    final assignments = await _client
        .from('class_lecturers')
        .select(
          'class_id,course_classes(${SupabaseAcademicQueries.classFields})',
        )
        .eq('lecturer_id', identity.profile.id)
        .timeout(_timeout);
    final classes = assignments
        .map((row) => row['course_classes'])
        .whereType<AcademicRow>()
        .toList();
    final ids = classes.map((row) => row['id'] as String).toList();
    final active = <String>{};
    final results = <TeachingClass>[];
    if (ids.isNotEmpty) {
      final rows = await Future.wait([
        _client
            .from('class_enrollments')
            .select(
              'id,class_id,students(nim,profiles!students_id_fkey(full_name))',
            )
            .inFilter('class_id', ids)
            .timeout(_timeout),
        _client
            .from('grade_components')
            .select('id,class_id,name,weight')
            .inFilter('class_id', ids)
            .timeout(_timeout),
        _client
            .from('grades')
            .select('enrollment_id,component_id,class_id,score')
            .inFilter('class_id', ids)
            .timeout(_timeout),
        _client
            .from('grade_publications')
            .select('class_id')
            .inFilter('class_id', ids)
            .timeout(_timeout),
      ]);
      final published = rows[3].map((row) => row['class_id']).toSet();
      for (final row in classes) {
        final id = row['id'] as String;
        if (row['semester_id'] == term?['id']) active.add(id);
        final students = [
          for (final enrollment in rows[0].where(
            (row) => row['class_id'] == id,
          ))
            if (enrollment['students'] case final AcademicRow student)
              StudentRow(
                enrollment['id'] as String,
                student['profiles']['full_name'] as String,
                student['nim'] as String,
              ),
        ];
        final schedules = (row['class_schedules'] as List<dynamic>)
            .cast<AcademicRow>();
        results.add(
          TeachingClass(
            info: queries.info(
              row,
              schedules.firstOrNull,
              seats: students.length + (row['reserved_seats'] as int),
            ),
            schedules: [
              for (final schedule in schedules) queries.info(row, schedule),
            ],
            students: students,
            components: [
              for (final component in rows[1].where(
                (row) => row['class_id'] == id,
              ))
                GradeComponent(
                  component['id'] as String,
                  id,
                  component['name'] as String,
                  (component['weight'] as num).toInt(),
                ),
            ],
            scores: {
              for (final score in rows[2].where((row) => row['class_id'] == id))
                '${score['enrollment_id']}|${score['component_id']}':
                    (score['score'] as num).toDouble(),
            },
            published: published.contains(id),
          ),
        );
      }
    }
    return LecturerData(
      name: identity.profile.fullName,
      nidn: identity.identifier ?? '',
      now: SupabaseAcademicQueries.campusNow(),
      classes: results,
      activeClassIds: active,
    );
  }

  Future<void> _command(
    String classId,
    String operation, [
    Map<String, Object?> fields = const {},
  ]) async {
    try {
      await _client
          .rpc(
            'change_class_grades',
            params: {
              'target_class': classId,
              'operation': operation,
              ...fields,
            },
          )
          .timeout(_timeout);
    } on PostgrestException catch (error) {
      throw GradeFailure(switch (error.code) {
        '42501' || '23503' => GradeIssue.unauthorized,
        _ when error.message == 'published_grades_locked' => GradeIssue.locked,
        _ when operation == 'weights' => GradeIssue.weightTotal,
        _ when operation == 'score' => GradeIssue.scoreRange,
        _ => GradeIssue.incomplete,
      });
    }
  }

  @override
  Future<void> publish(String classId) => _command(classId, 'publish');

  @override
  Future<void> saveWeights(String classId, Map<String, int> weights) =>
      _command(classId, 'weights', {'weights': weights});

  @override
  Future<void> setScore(
    String enrollmentId,
    String componentId,
    double score,
  ) async {
    final enrollment = await _client
        .from('class_enrollments')
        .select('class_id')
        .eq('id', enrollmentId)
        .maybeSingle()
        .timeout(_timeout);
    if (enrollment == null) throw GradeFailure(GradeIssue.unauthorized);
    await _command(enrollment['class_id'] as String, 'score', {
      'target_enrollment': enrollmentId,
      'target_component': componentId,
      'score_value': score,
    });
  }
}
