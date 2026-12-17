import 'dart:async';
import 'dart:io';

import 'package:campus_app/features/admin/models/admin_models.dart';
import 'package:campus_app/features/admin/repositories/supabase_announcement_admin_repository.dart';
import 'package:campus_app/features/admin/repositories/supabase_billing_admin_repository.dart';
import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/supabase_payment_repository.dart';
import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/repositories/supabase_notification_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of administrator billing, announcements, notices and Realtime.
/// Skipped in a normal `flutter test`. supabase/tests/admin_backend_local.ps1
/// creates temporary accounts, runs this file and cleans up afterwards.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null
      ? 'Run supabase/tests/admin_backend_local.ps1'
      : false;

  final clients = <SupabaseClient>[];
  Future<(SupabaseClient, String)> signIn(String who) async {
    final client = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(client);
    final response = await client.auth.signInWithPassword(
      email: env['KAMPUSONE_ADMIN_${who}_EMAIL']!,
      password: env['KAMPUSONE_ADMIN_PASSWORD']!,
    );
    return (client, response.user!.id);
  }

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
  });

  group('Admin backend Supabase lokal', skip: skip, () {
    test('bills are validated and a payment settles once', () async {
      final (adminClient, adminId) = await signIn('ADMIN');
      final (studentClient, studentId) = await signIn('STUDENT');
      final admin = SupabaseBillingAdminRepository(adminClient, adminId);
      final student = env['KAMPUSONE_ADMIN_STUDENT_PROFILE']!;
      final semester = env['KAMPUSONE_ADMIN_SEMESTER']!;

      expect((await admin.students()).map((row) => row.id), contains(student));
      expect(
        (await admin.semesters()).map((row) => row.id),
        contains(semester),
      );

      await admin.saveBill(
        student: student,
        semester: semester,
        amount: 1250000,
        due: DateTime(2027, 1, 10),
      );
      final billRow = (await admin.bills()).singleWhere(
        (row) => row.bill.studentId == student,
      );
      expect(billRow.bill.totalAmount, 1250000);
      expect(billRow.bill.status, 'unpaid');
      await expectLater(
        admin.saveBill(
          student: student,
          semester: semester,
          amount: 1,
          due: DateTime(2027, 1, 11),
        ),
        throwsA(AdminIssue.duplicate),
      );

      final payments = SupabasePaymentRepository(
        studentClient,
        studentId,
        DateTime.now,
      );
      final started = await payments.start(billRow.bill.id, Method.va);
      expect(started.status, PaymentStatus.pending);
      await admin.settle(started.id, PaymentStatus.success);
      final paid = (await admin.bills()).singleWhere(
        (row) => row.bill.id == billRow.bill.id,
      );
      expect(paid.bill.status, 'paid');
      expect((await payments.history()).single.status, PaymentStatus.success);
      // Applying the same final outcome is idempotent.
      await admin.settle(started.id, PaymentStatus.success);
      await expectLater(
        admin.saveBill(
          id: billRow.bill.id,
          student: student,
          semester: semester,
          amount: 999000,
          due: DateTime(2027, 1, 12),
        ),
        throwsA(AdminIssue.inUse),
      );
      await expectLater(
        studentClient.rpc<String>(
          'admin_save_bill',
          params: {
            'target_id': null,
            'target_student': student,
            'target_semester': semester,
            'amount_rp': 1,
            'due_on': '2027-01-10',
          },
        ),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });

    test('announcements reach the target, Realtime and the inbox', () async {
      final (adminClient, adminId) = await signIn('ADMIN');
      final (studentClient, studentId) = await signIn('STUDENT');
      final (lecturerClient, _) = await signIn('LECTURER');
      final admin = SupabaseAnnouncementAdminRepository(adminClient);
      final title = 'Uji pengumuman ${DateTime.now().microsecondsSinceEpoch}';
      const body = 'Isi pengumuman integrasi lokal.';

      final received = Completer<void>();
      final subscribed = Completer<void>();
      final channel = studentClient.channel(
        'admin-announcement:${DateTime.now().microsecondsSinceEpoch}',
      );
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'recipient_id',
          value: studentId,
        ),
        callback: (payload) {
          if (payload.newRecord['event_key'] == 'adminAnnouncement' &&
              !received.isCompleted) {
            received.complete();
          }
        },
      );
      channel.subscribe((status, _) {
        if (status == RealtimeSubscribeStatus.subscribed &&
            !subscribed.isCompleted) {
          subscribed.complete();
        }
      });
      await subscribed.future.timeout(const Duration(seconds: 10));
      await admin.publish(title, body, 'student');
      await received.future.timeout(const Duration(seconds: 10));

      final visible = await studentClient
          .from('announcements')
          .select('id,title,withdrawn_at')
          .eq('title', title);
      expect(visible, hasLength(1));
      expect(
        await lecturerClient
            .from('announcements')
            .select('id')
            .eq('title', title),
        isEmpty,
      );
      final notices = SupabaseNotificationRepository(
        studentClient,
        studentId,
        UserRole.student,
      );
      final notice = (await notices.list()).firstWhere(
        (row) =>
            row.event == NoticeEvent.adminAnnouncement &&
            row.detail.contains(title),
      );
      expect(notice.read, isFalse);
      expect(await notices.mark(notice.id), isTrue);
      expect(await notices.mark(notice.id), isFalse);
      expect(await notices.unread(), greaterThanOrEqualTo(0));

      await admin.withdraw(visible.single['id'] as String);
      expect(
        await studentClient
            .from('announcements')
            .select('id')
            .eq('title', title),
        isEmpty,
      );
      await studentClient.removeChannel(channel);
    });
  });
}
