import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/providers/app_providers.dart';
import 'supabase_academic_repository.dart';
import '../models/planned_meeting.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../../shared/models/user_role.dart';
export '../models/planned_meeting.dart';

abstract interface class MeetingRepository {
  Future<List<PlannedMeeting>> meetings();
}

class SupabaseMeetingRepository implements MeetingRepository {
  SupabaseMeetingRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<PlannedMeeting>> meetings() async {
    final rows = await _client
        .from('class_meetings')
        .select(
          'id,class_id,number,meeting_date,starts_at,ends_at,topic,description,rooms(name),course_classes(section,courses(name))',
        )
        .not('meeting_date', 'is', null)
        .order('meeting_date')
        .order('starts_at')
        .timeout(SupabaseAcademicQueries.timeout);
    return [
      for (final row in rows)
        PlannedMeeting(
          id: row['id'] as String,
          classId: row['class_id'] as String,
          course: row['course_classes']['courses']['name'] as String,
          section: row['course_classes']['section'] as String,
          number: row['number'] as int,
          date: DateTime.parse("${row['meeting_date']}T00:00:00Z"),
          start: (row['starts_at'] as String).substring(0, 5),
          end: (row['ends_at'] as String).substring(0, 5),
          room: row['rooms']['name'] as String,
          topic: row['topic'] as String,
          description: row['description'] as String,
        ),
    ];
  }
}

class MockMeetingRepository implements MeetingRepository {
  MockMeetingRepository(this.rows);
  final List<PlannedMeeting> rows;
  @override
  Future<List<PlannedMeeting>> meetings() async => rows;
}

final meetingRepositoryProvider = Provider<MeetingRepository?>((ref) {
  ref.watch(currentProfileProvider);
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseMeetingRepository(client);
  final db = ref.watch(mockDatabaseProvider);
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  final scope = switch (role) {
    UserRole.lecturer =>
      db.classLecturers
          .where(
            (link) => db.lecturers.any(
              (teacher) =>
                  teacher.id == link.lecturerId &&
                  teacher.profileId == profile?.id,
            ),
          )
          .map((link) => link.classId)
          .toSet(),
    UserRole.student =>
      db.classes
          .where((c) => db.classRecipients(c.id).contains(profile?.id))
          .map((c) => c.id)
          .toSet(),
    _ => <String>{},
  };
  return MockMeetingRepository(
    db.plannedMeetings.where((m) => scope.contains(m.classId)).toList(),
  );
});

final plannedMeetingsProvider =
    FutureProvider.autoDispose<List<PlannedMeeting>>(
      (ref) async =>
          await ref.watch(meetingRepositoryProvider)?.meetings() ?? const [],
    );
