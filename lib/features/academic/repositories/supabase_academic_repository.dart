import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/academic_models.dart';
import 'academic_repository.dart';

typedef AcademicRow = Map<String, dynamic>;

class SupabaseAcademicQueries {
  SupabaseAcademicQueries(this.client);
  final SupabaseClient client;
  static const timeout = Duration(seconds: 15);
  static const classFields =
      'id,section,semester_id,capacity,required,reserved_seats,'
      'courses(code,name,credits),class_schedules(weekday,starts_at,ends_at,rooms(code)),'
      'class_lecturers(lecturer_id,lecturers(profiles!lecturers_id_fkey(full_name)))';

  static DateTime campusNow() =>
      DateTime.now().toUtc().add(const Duration(hours: 7));

  Future<AcademicRow?> activeTerm() async => client
      .from('semesters')
      .select('id,code')
      .eq('active', true)
      .maybeSingle()
      .timeout(timeout);

  ClassInfo info(
    AcademicRow row,
    AcademicRow? schedule, {
    int? seats,
    List<String> prerequisites = const [],
  }) {
    final course = row['courses'] as AcademicRow;
    final teachers = row['class_lecturers'] as List<dynamic>;
    return ClassInfo(
      classId: row['id'] as String,
      code: course['code'] as String,
      name: course['name'] as String,
      credits: course['credits'] as int,
      day: schedule?['weekday'] as int? ?? 0,
      start: (schedule?['starts_at'] as String?)?.substring(0, 5) ?? '—',
      end: (schedule?['ends_at'] as String?)?.substring(0, 5) ?? '—',
      room: (schedule?['rooms'] as AcademicRow?)?['code'] as String? ?? '—',
      lecturer: teachers
          .map((row) => row['lecturers']?['profiles']?['full_name'])
          .whereType<String>()
          .join(', '),
      capacity: row['capacity'] as int,
      filled: seats ?? row['reserved_seats'] as int,
      isRequired: row['required'] as bool,
      prerequisite: prerequisites.isEmpty ? null : prerequisites.join(', '),
      prerequisites: prerequisites,
    );
  }
}

class SupabaseAcademicRepository implements AcademicRepository {
  SupabaseAcademicRepository(this._client, this._student);
  final SupabaseClient _client;
  final String _student;
  static const _timeout = SupabaseAcademicQueries.timeout;

  @override
  Future<AcademicData> load() async {
    final queries = SupabaseAcademicQueries(_client);
    final term = await queries.activeTerm();
    final termId = term?['id'] as String?;
    final rows = await Future.wait([
      _client
          .from('study_plans')
          .select(
            'id,semester_id,status,max_credits,semesters(code),'
            'study_plan_items(class_id),study_plan_approvals(note,decided_at)',
          )
          .eq('student_id', _student)
          .timeout(_timeout),
      _client
          .from('class_enrollments')
          .select(
            'id,class_id,course_classes(${SupabaseAcademicQueries.classFields})',
          )
          .eq('student_id', _student)
          .timeout(_timeout),
      _client
          .from('final_grades')
          .select('class_id,final_score,grade_point,passed')
          .timeout(_timeout),
      _client
          .from('semesters')
          .select('id,code')
          .order('starts_on')
          .timeout(_timeout),
    ]);
    final plans = rows[0];
    final plan = plans.where((row) => row['semester_id'] == termId).firstOrNull;
    final history =
        (plan?['study_plan_approvals'] as List<dynamic>? ?? [])
            .cast<AcademicRow>()
          ..sort(
            (a, b) => (b['decided_at'] as String).compareTo(
              a['decided_at'] as String,
            ),
          );
    final classes = {
      for (final enrollment in rows[1])
        if (enrollment['course_classes'] case final AcademicRow row)
          row['id'] as String: row,
    };
    final semesters = <String, ({int index, String label})>{};
    for (final (index, row) in rows[3].indexed) {
      final label = row['code'] as String;
      semesters[row['id'] as String] = (index: index + 1, label: label);
    }
    final grades = <GradeRow>[];
    for (final result in rows[2]) {
      final courseClass = classes[result['class_id']];
      if (courseClass == null) continue;
      final course = courseClass['courses'] as AcademicRow;
      final semester = semesters[courseClass['semester_id']]!;
      grades.add(
        GradeRow(
          course['code'] as String,
          course['name'] as String,
          course['credits'] as int,
          semester.index,
          (result['final_score'] as num).toDouble(),
          (result['grade_point'] as num).toDouble(),
          publishedPass: result['passed'] as bool,
          semesterLabel: semester.label,
        ),
      );
    }
    final enrolled = [
      for (final row in classes.values.where(
        (row) => row['semester_id'] == termId,
      ))
        for (final schedule
            in (row['class_schedules'] as List<dynamic>).cast<AcademicRow>())
          queries.info(row, schedule),
    ];

    final offered = <ClassInfo>[];
    var maxCredits = plan?['max_credits'] as int? ?? 9;
    if (termId != null) {
      final policy = await _client
          .from('academic_policies')
          .select('max_credits')
          .eq('semester_id', termId)
          .maybeSingle()
          .timeout(_timeout);
      maxCredits =
          plan?['max_credits'] as int? ?? policy?['max_credits'] as int? ?? 9;
      final offerings = await _client
          .from('course_classes')
          .select('${SupabaseAcademicQueries.classFields},course_id')
          .eq('semester_id', termId)
          .timeout(_timeout);
      final requirements = await _client
          .from('course_prerequisites')
          .select(
            'course_id,courses!course_prerequisites_prerequisite_id_fkey(code)',
          )
          .timeout(_timeout);
      offered.addAll(
        await Future.wait(
          offerings.map((row) async {
            final schedules = (row['class_schedules'] as List<dynamic>)
                .cast<AcademicRow>();
            final prerequisites = requirements
                .where((req) => req['course_id'] == row['course_id'])
                .map((req) => req['courses']?['code'])
                .whereType<String>();
            final seats = await _client
                .rpc<int?>(
                  'class_seat_usage',
                  params: {'target_class': row['id']},
                )
                .timeout(_timeout);
            return queries.info(
              row,
              schedules.firstOrNull,
              seats: seats,
              prerequisites: prerequisites.toList(),
            );
          }),
        ),
      );
    }
    return AcademicData(
      now: SupabaseAcademicQueries.campusNow(),
      grades: grades,
      enrolled: enrolled,
      offered: offered,
      plannedIds: ((plan?['study_plan_items'] as List<dynamic>?) ?? [])
          .map((row) => row['class_id'] as String)
          .toSet(),
      planStatus: plan?['status'] as String? ?? 'draft',
      planNote: history.firstOrNull?['note'] as String? ?? '',
      planSemesterId: term?['code'] as String? ?? '—',
      history: plans
          .map(
            (row) => (
              semesterId: row['semesters']['code'] as String,
              status: row['status'] as String,
            ),
          )
          .toList(),
      maxCredits: maxCredits,
    );
  }

  Future<void> _change(String operation, String? classId) async {
    await _client
        .rpc(
          'change_my_study_plan',
          params: {'target_class': classId, 'operation': operation},
        )
        .timeout(_timeout);
  }

  @override
  Future<void> setPlanned(String classId, bool planned) =>
      _change(planned ? 'add' : 'remove', classId);

  @override
  Future<void> submitPlan() => _change('submit', null);
}
