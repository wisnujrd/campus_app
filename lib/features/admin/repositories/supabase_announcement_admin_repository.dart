import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_billing_admin_repository.dart';

typedef AdminNoticeRow = ({
  String id,
  String title,
  String body,
  String target,
  DateTime time,
  bool withdrawn,
});

/// Campus announcements for administrators. Reads follow RLS; publishing and
/// withdrawing go through RPCs that also create the recipient notices.
class SupabaseAnnouncementAdminRepository {
  SupabaseAnnouncementAdminRepository(this._client);
  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 20);

  Future<List<AdminNoticeRow>> list() async {
    final rows = await _client
        .from('announcements')
        .select('id,title,body,target_role,published_at,withdrawn_at')
        .order('published_at', ascending: false)
        .limit(200)
        .timeout(_timeout);
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          title: row['title'] as String,
          body: row['body'] as String,
          target: row['target_role'] as String,
          time: DateTime.parse(row['published_at'] as String).toLocal(),
          withdrawn: row['withdrawn_at'] != null,
        ),
    ];
  }

  Future<void> publish(String title, String body, String target) async {
    try {
      await _client
          .rpc<String>(
            'publish_announcement',
            params: {
              'announcement_title': title,
              'announcement_body': body,
              'target': target,
            },
          )
          .timeout(_timeout);
    } on PostgrestException catch (error) {
      if (adminIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }

  Future<void> withdraw(String id) async {
    try {
      await _client
          .rpc<void>('withdraw_announcement', params: {'target': id})
          .timeout(_timeout);
    } on PostgrestException catch (error) {
      if (adminIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }
}
