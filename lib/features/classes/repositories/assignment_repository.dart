import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/mock/mock_database.dart';
import '../../notifications/models/campus_notice.dart';
import '../../academic/repositories/supabase_academic_repository.dart';

abstract interface class AssignmentRepository {
  Future<List<AcademicRow>> list();
  Future<void> change(
    String action,
    String id, {
    String? teacher,
    String note = '',
  });
}

class SupabaseAssignmentRepository implements AssignmentRepository {
  SupabaseAssignmentRepository(this.client);
  final SupabaseClient client;

  @override
  Future<List<AcademicRow>> list() async =>
      (await client
                  .rpc('lecturer_assignment_overview')
                  .timeout(SupabaseAcademicQueries.timeout)
              as List)
          .cast<AcademicRow>();

  @override
  Future<void> change(
    String action,
    String id, {
    String? teacher,
    String note = '',
  }) async {
    await client
        .rpc(
          'change_lecturer_assignment',
          params: {
            'command': action,
            'target': id,
            'teacher': teacher,
            'reason': note,
          },
        )
        .timeout(SupabaseAcademicQueries.timeout);
  }
}

final assignmentRepositoryProvider = Provider<AssignmentRepository>((ref) {
  final actor = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseAssignmentRepository(client);
  return MockAssignmentRepository(
    ref.watch(mockDatabaseProvider),
    actor!.id,
    role!,
  );
});
final assignmentsProvider = FutureProvider.autoDispose<List<AcademicRow>>(
  (ref) => ref.watch(assignmentRepositoryProvider).list(),
);

class MockAssignmentRepository implements AssignmentRepository {
  MockAssignmentRepository(this.db, this.actor, this.role);
  final MockDatabase db;
  final String actor;
  final UserRole role;

  @override
  Future<List<AcademicRow>> list() async => db.teachingAssignments
      .where((row) => role == UserRole.admin || row['recipient'] == actor)
      .toList()
      .reversed
      .toList();

  @override
  Future<void> change(
    String action,
    String id, {
    String? teacher,
    String note = '',
  }) async {
    if (action == 'propose') {
      if (role != UserRole.admin) throw StateError('assignment_forbidden');
      final lecturer = db.lecturers.where((l) => l.id == teacher).firstOrNull;
      final course = db.classes.where((c) => c.id == id).firstOrNull;
      final meetings = db.plannedMeetings
          .where((m) => m.classId == id)
          .toList();
      if (lecturer == null ||
          course == null ||
          meetings.isEmpty ||
          db.inactiveProfiles.contains(lecturer.profileId) ||
          db.classLecturers.any((a) => a.classId == id) ||
          db.teachingAssignments.any(
            (a) => a['class_id'] == id && a['status'] != 'rejection_approved',
          )) {
        throw StateError('assignment_unavailable');
      }
      final reserved = {
        for (final link in db.classLecturers)
          if (link.lecturerId == teacher) link.classId,
        for (final row in db.teachingAssignments)
          if (row['teacher'] == teacher &&
              row['status'] != 'rejection_approved')
            row['class_id'] as String,
      };
      final conflicting = meetings.any(
        (m) =>
            db.plannedMeetings.any(
              (other) =>
                  reserved.contains(other.classId) &&
                  m.date == other.date &&
                  m.start.compareTo(other.end) < 0 &&
                  other.start.compareTo(m.end) < 0,
            ) ||
            db.schedules.any(
              (other) =>
                  reserved.contains(other.classId) &&
                  !db.plannedMeetings.any((x) => x.classId == other.classId) &&
                  m.date.weekday == other.dayOfWeek &&
                  m.start.compareTo(other.endTime) < 0 &&
                  other.startTime.compareTo(m.end) < 0,
            ),
      );
      if (conflicting) throw StateError('lecturer_schedule_conflict');
      final row = <String, dynamic>{
        'id': 'teaching-${db.teachingAssignments.length + 1}',
        'class_id': id,
        'teacher': teacher,
        'recipient': lecturer.profileId,
        'admin': actor,
        'lecturer': db.profiles
            .firstWhere((p) => p.id == lecturer.profileId)
            .fullName,
        'section': course.classCode,
        'course': meetings.first.course,
        'semester': course.semesterId,
        'capacity': db.classInfo[id]!.capacity,
        'meetings': [
          for (final m in meetings)
            <String, dynamic>{
              'number': m.number,
              'meeting_date': m.date.toIso8601String().split('T').first,
              'starts_at': m.start,
              'ends_at': m.end,
              'room': m.room,
              'topic': m.topic,
              'description': m.description,
            },
        ],
        'events': <AcademicRow>[],
      };
      db.teachingAssignments.add(row);
      _event(row, 'pending', note);
      return;
    }
    final row = (await list()).firstWhere((a) => a['id'] == id);
    final current = row['status'];
    final next = switch (action) {
      'accept'
          when role == UserRole.lecturer &&
              ['pending', 'reconsider'].contains(current) =>
        'accepted',
      'reject'
          when role == UserRole.lecturer &&
              ['pending', 'reconsider'].contains(current) &&
              note.trim().isNotEmpty =>
        'rejection_requested',
      'approve_rejection'
          when role == UserRole.admin && current == 'rejection_requested' =>
        'rejection_approved',
      'return_rejection'
          when role == UserRole.admin && current == 'rejection_requested' =>
        'reconsider',
      _ => throw StateError('assignment_transition_invalid'),
    };
    if (next == 'accepted') {
      db.classLecturers.add((
        classId: row['class_id'] as String,
        lecturerId: row['teacher'] as String,
      ));
      final info = db.classInfo[row['class_id']]!;
      db.classInfo[row['class_id'] as String] = (
        capacity: info.capacity,
        reservedSeats: info.reservedSeats,
        isRequired: info.isRequired,
        prerequisite: info.prerequisite,
        lecturer: row['lecturer'] as String,
      );
    }
    _event(row, next, note);
  }

  void _event(AcademicRow row, String status, String note) {
    row['status'] = status;
    (row['events'] as List<AcademicRow>).add({
      'actor_id': actor,
      'status': status,
      'note': note,
      'created_at': DateTime.now().toIso8601String(),
    });
    final admin = role == UserRole.admin;
    db.notify(
      row[admin ? 'recipient' : 'admin'] as String,
      NoticeKind.academic,
      NoticeEvent.lecturerAssignment,
      row['class_id'] as String,
      admin ? '/classes' : '/admin/master',
      status,
      DateTime.now(),
      version: (row['events'] as List).length.toString(),
    );
  }
}
