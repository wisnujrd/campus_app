import 'dart:io';

import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/repositories/supabase_notification_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the notification adapter against the local Supabase stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/notifications_local.ps1
/// creates two temporary students with notices, passes them in through the
/// environment, runs this file and deletes everything again.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null
      ? 'Run supabase/tests/notifications_local.ps1'
      : false;

  final clients = <SupabaseClient>[];
  SupabaseClient client() {
    final created = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(created);
    return created;
  }

  Future<SupabaseNotificationRepository> signIn(String who) async {
    final session = client();
    final response = await session.auth.signInWithPassword(
      email: env['KAMPUSONE_NOTICE_${who}_EMAIL']!,
      password: env['KAMPUSONE_NOTICE_PASSWORD']!,
    );
    return SupabaseNotificationRepository(
      session,
      response.user!.id,
      UserRole.student,
    );
  }

  tearDown(() async {
    for (final session in clients) {
      await session.dispose();
    }
    clients.clear();
  });

  group('Notifikasi Supabase lokal', skip: skip, () {
    test('a student reads, counts and marks only their own notices', () async {
      final a = await signIn('A');
      final b = await signIn('B');
      final otherNotice = env['KAMPUSONE_NOTICE_B_ID']!;

      // Four rows for A: two unread, one read, one event the app does not know.
      final listed = await a.list();
      expect(listed.map((n) => n.event), [
        NoticeEvent.letter,
        NoticeEvent.gradesPublished,
        NoticeEvent.payment,
      ]);
      expect(listed.first.detail, 'submitted');
      expect(listed.first.route, '/administration');
      expect(listed.map((n) => n.read), [false, false, true]);
      expect(listed.every((n) => n.recipient == a.profile), isTrue);
      expect(listed.map((n) => n.id), isNot(contains(otherNotice)));
      expect(await a.unread(), 2);

      // Another student's notice is invisible and cannot be marked.
      expect(await a.mark(otherNotice), isFalse);
      expect(await b.unread(), 1);
      expect((await b.list()).single.id, otherNotice);

      expect(await a.mark(listed.first.id), isTrue);
      expect(await a.mark(listed.first.id), isFalse);
      expect(await a.unread(), 1);

      await a.markAll();
      expect(await a.unread(), 0);
      expect((await a.list()).every((n) => n.read), isTrue);
      expect(await b.unread(), 1);
    });

    test('a client without a session cannot read notices', () async {
      final anonymous = SupabaseNotificationRepository(
        client(),
        env['KAMPUSONE_NOTICE_A_PROFILE']!,
        UserRole.student,
      );
      await expectLater(anonymous.list(), throwsA(isA<PostgrestException>()));
      await expectLater(
        anonymous.markAll(),
        throwsA(isA<PostgrestException>()),
      );
    });
  });
}
