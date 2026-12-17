import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/user_role.dart';
import '../models/campus_notice.dart';
import 'notification_repository.dart';

/// Notices from public.notifications.
///
/// RLS already limits rows to the signed-in profile. The recipient filter
/// lets the inbox index serve the query. Events this version cannot show are
/// left out of both the list and the badge count. Marking goes through
/// mark_notifications_read, which only touches the caller's own rows.
class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client, this.profile, this.role);
  final SupabaseClient _client;
  final String profile;
  final UserRole role;

  /// The inbox shows the newest notices only.
  static const limit = 100;
  static const _timeout = Duration(seconds: 20);
  static const _columns =
      'id,category,event_key,entity_id,payload,created_at,read_at';
  static final _events = [for (final event in NoticeEvent.values) event.name];

  @override
  Future<List<CampusNotice>> list() async {
    final rows = await _client
        .from('notifications')
        .select(_columns)
        .eq('recipient_id', profile)
        .inFilter('event_key', _events)
        .order('created_at')
        .limit(limit)
        .timeout(_timeout);
    return [
      for (final row in rows)
        if (noticeFromRow(row, profile, role) case final notice?) notice,
    ];
  }

  @override
  Future<int> unread() => _client
      .from('notifications')
      .count()
      .eq('recipient_id', profile)
      .inFilter('event_key', _events)
      .isFilter('read_at', null)
      .timeout(_timeout);

  @override
  Future<bool> mark(String id) async {
    final changed = await _client
        .rpc<int>('mark_notifications_read', params: {'target_notice': id})
        .timeout(_timeout);
    return changed > 0;
  }

  @override
  Future<void> markAll() =>
      _client.rpc<int>('mark_notifications_read').timeout(_timeout);
}

/// A notifications row as a notice, or null for a category or event this
/// version of the app does not know yet.
CampusNotice? noticeFromRow(
  Map<String, dynamic> row,
  String recipient,
  UserRole role,
) {
  final kind = NoticeKind.values.asNameMap()[row['category']];
  final event = NoticeEvent.values.asNameMap()[row['event_key']];
  if (kind == null || event == null) return null;
  final payload = row['payload'];
  final status = payload is Map ? payload['status'] : null;
  return CampusNotice(
    row['id'] as String,
    recipient,
    kind,
    event,
    row['entity_id'] as String? ?? '',
    kind == NoticeKind.learning &&
            payload is Map &&
            payload['class_id'] is String
        ? Uri(
            path: '/elearning',
            queryParameters: {'class': payload['class_id'] as String},
          ).toString()
        : noticeRoute(event, role),
    DateTime.parse(row['created_at'] as String).toLocal(),
    status is String ? status : '',
  )..read = row['read_at'] != null;
}

/// Where a notice leads, matching the routes the demo store uses.
String noticeRoute(NoticeEvent event, UserRole role) => switch (event) {
  NoticeEvent.letter => '/administration',
  NoticeEvent.planSubmitted =>
    role == UserRole.admin ? '/admin/plans' : '/study-plan',
  NoticeEvent.planDecision => '/study-plan',
  NoticeEvent.adminAnnouncement => '/notifications',
  NoticeEvent.attendanceOpened ||
  NoticeEvent.attendanceRecorded => '/attendance',
  NoticeEvent.payment => '/finance',
  NoticeEvent.learningPublished ||
  NoticeEvent.learningAssignment ||
  NoticeEvent.learningAnnouncement ||
  NoticeEvent.deadline ||
  NoticeEvent.feedback => '/elearning',
  NoticeEvent.gradesPublished => '/grades',
  NoticeEvent.lecturerAssignment =>
    role == UserRole.admin ? '/admin/master?section=assignments' : '/classes',
};
