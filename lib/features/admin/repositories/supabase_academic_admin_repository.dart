import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/providers/app_providers.dart';
import '../../academic/repositories/supabase_academic_repository.dart';

class SupabaseAcademicAdminRepository {
  SupabaseAcademicAdminRepository(this.client);
  final SupabaseClient client;
  static const timeout = SupabaseAcademicQueries.timeout;

  Future<List<AcademicRow>> rows(String table, [String fields = '*']) async =>
      client.from(table).select(fields).timeout(timeout);

  Future<List<AcademicRow>> plans() async => client
      .from('study_plans')
      .select(
        'id,status,max_credits,updated_at,semesters(code),students(nim,profiles!students_id_fkey(full_name)),'
        'study_plan_items(course_classes(section,courses(code,name,credits))),'
        'study_plan_approvals(decision,note,decided_at)',
      )
      .neq('status', 'draft')
      .order('updated_at', ascending: false)
      .timeout(timeout);

  Future<void> decide(String plan, String decision, String note) async {
    await client
        .rpc(
          'decide_study_plan',
          params: {'target_plan': plan, 'decision': decision, 'note': note},
        )
        .timeout(timeout);
  }

  Future<void> write(
    String entity,
    String operation,
    String? id,
    AcademicRow fields,
  ) async {
    await client
        .rpc(
          'write_academic_master',
          params: {
            'entity': entity,
            'operation': operation,
            'target': id,
            'fields': fields,
          },
        )
        .timeout(timeout);
  }

  Future<String> createPlannedClass(
    AcademicRow fields,
    List<AcademicRow> agendas,
  ) async {
    return await client
        .rpc<String>(
          'create_planned_class',
          params: {
            'details': {
              for (final key in [
                'course_id',
                'semester_id',
                'section',
                'capacity',
                'required',
              ])
                key: fields[key],
            },
            'room': fields['room_id'],
            'first_on': fields['starts_on'],
            'day_of_week': int.parse(fields['weekday'] as String),
            'begins': fields['starts_at'],
            'finishes': fields['ends_at'],
            'agendas': agendas,
          },
        )
        .timeout(timeout);
  }

  Future<List<AcademicRow>> assignmentCandidates(String id) async =>
      (await client
                  .rpc('lecturer_assignment_candidates', params: {'target': id})
                  .timeout(timeout)
              as List)
          .cast<AcademicRow>();
  Future<List<AcademicRow>> classDirectory() => rows(
    'course_classes',
    '*,courses(code,name),semesters(code,active),class_schedules(weekday,starts_at,ends_at,rooms(name)),class_meetings(id,number,meeting_date,topic,description),class_enrollments(count)',
  );
  Future<List<AcademicRow>> classRoster(String id) async => client
      .from('class_enrollments')
      .select('students(nim,profiles!students_id_fkey(full_name))')
      .eq('class_id', id)
      .timeout(timeout);
  Future<void> updateMeeting(AcademicRow values) async {
    await client
        .rpc(
          'update_class_meeting',
          params: {
            'target': values['id'],
            'scheduled_on': values['meeting_date'] == ''
                ? null
                : values['meeting_date'],
            'title': values['topic'],
            'summary': values['description'],
          },
        )
        .timeout(timeout);
  }

  Future<void> link(
    String entity,
    bool link,
    String parent,
    String child,
  ) async {
    await client
        .rpc(
          'write_academic_relation',
          params: {
            'entity': entity,
            'link': link,
            'parent': parent,
            'child': child,
          },
        )
        .timeout(timeout);
  }

  Future<Map<String, int>> dashboard() async {
    final result = await Future.wait([
      client.from('students').count().timeout(timeout),
      client.from('lecturers').count().timeout(timeout),
      client.from('course_classes').count().timeout(timeout),
      client
          .from('study_plans')
          .count()
          .eq('status', 'submitted')
          .timeout(timeout),
    ]);
    return <String, int>{
      'students': result[0],
      'lecturers': result[1],
      'classes': result[2],
      'plans': result[3],
    };
  }
}

final academicAdminRepositoryProvider =
    Provider<SupabaseAcademicAdminRepository>((ref) {
      return SupabaseAcademicAdminRepository(
        ref.watch(supabaseClientProvider)!,
      );
    });

final academicAdminOverviewProvider =
    FutureProvider.autoDispose<Map<String, int>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(academicAdminRepositoryProvider).dashboard();
    });

final academicAdminPlansProvider =
    FutureProvider.autoDispose<List<AcademicRow>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(academicAdminRepositoryProvider).plans();
    });

final academicAdminRowsProvider = FutureProvider.autoDispose
    .family<List<AcademicRow>, String>((ref, table) {
      ref.watch(sessionProvider);
      return ref.watch(academicAdminRepositoryProvider).rows(table);
    });

final classDirectoryProvider = FutureProvider.autoDispose<List<AcademicRow>>(
  (ref) => ref.watch(academicAdminRepositoryProvider).classDirectory(),
);
final adminClassRosterProvider = FutureProvider.autoDispose
    .family<List<AcademicRow>, String>(
      (ref, id) => ref.watch(academicAdminRepositoryProvider).classRoster(id),
    );
