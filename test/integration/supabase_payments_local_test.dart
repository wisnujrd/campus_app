import 'dart:io';

import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/supabase_payment_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the tuition adapter against the local stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/payments_local.ps1
/// creates two temporary students with bills and transactions, passes them in
/// through the environment, runs this file and deletes everything again.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null ? 'Run supabase/tests/payments_local.ps1' : false;

  final clients = <SupabaseClient>[];
  SupabaseClient client() {
    final client = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(client);
    return client;
  }

  Future<SupabaseClient> signIn(String who) async {
    final signed = client();
    await signed.auth.signInWithPassword(
      email: env['KAMPUSONE_PAY_${who}_EMAIL']!,
      password: env['KAMPUSONE_PAY_PASSWORD']!,
    );
    return signed;
  }

  String profile(String who) => env['KAMPUSONE_PAY_${who}_PROFILE']!;

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
  });

  group('UKT Supabase lokal', skip: skip, () {
    test('a student reads own bills and transactions, newest first', () async {
      final a = SupabasePaymentRepository(
        await signIn('A'),
        profile('A'),
        DateTime.now,
      );
      expect(a.transactions, isTrue);

      final bills = await a.bills();
      expect(bills.map((b) => b.semesterId), ['sm-6', 'sm-5']);
      expect(bills.map((b) => b.status), ['paid', 'unpaid']);
      expect(bills.map((b) => b.totalAmount), [6000000, 5500000]);
      expect(bills.every((b) => b.studentId == profile('A')), isTrue);
      expect(bills.last.dueDate, DateTime(2026, 12, 20));

      final history = await a.history();
      // The lapsed pending transaction reads as expired; nothing was written.
      expect(history.map((p) => p.status), [
        PaymentStatus.expired,
        PaymentStatus.failed,
        PaymentStatus.success,
      ]);
      expect(history.map((p) => p.method), [Method.va, Method.qris, Method.va]);
      expect(history.first.finished, isNull);
      expect(history.last.finished, isNotNull);
      expect(history.last.billId, bills.first.id);
      for (final p in history) {
        expect(p.created.isUtc, isFalse);
        expect(p.expires.isAfter(p.created), isTrue);
      }
    });

    test('students never see each other\'s bills', () async {
      final signedA = await signIn('A');
      final b = SupabasePaymentRepository(
        await signIn('B'),
        profile('B'),
        DateTime.now,
      );
      final bBills = await b.bills();
      expect(bBills.single.totalAmount, 5000000);
      expect((await b.history()).single.status, PaymentStatus.pending);

      // Asking for another student's id with A's session returns nothing.
      final prying = SupabasePaymentRepository(
        signedA,
        profile('B'),
        DateTime.now,
      );
      expect(await prying.bills(), isEmpty);
      expect(await prying.history(), isEmpty);
      final own = SupabasePaymentRepository(
        signedA,
        profile('A'),
        DateTime.now,
      );
      final ownIds = {for (final bill in await own.bills()) bill.id};
      expect(ownIds.contains(bBills.single.id), isFalse);
    });

    test('the client cannot write bills or transactions', () async {
      final signed = await signIn('B');
      final bill = (await SupabasePaymentRepository(
        signed,
        profile('B'),
        DateTime.now,
      ).bills()).single;
      await expectLater(
        signed.from('bills').update({'amount_rp': 1}).eq('id', bill.id),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        signed.rpc<String>(
          'apply_verified_payment',
          params: {
            'target_payment': bill.id,
            'event_key': 'client-forged',
            'outcome': 'success',
          },
        ),
        throwsA(isA<PostgrestException>()),
      );
      final again = (await SupabasePaymentRepository(
        signed,
        profile('B'),
        DateTime.now,
      ).bills()).single;
      expect(again.status, 'unpaid');
      expect(again.totalAmount, 5000000);
    });

    test('a student starts, checks and cancels own transactions', () async {
      final a = SupabasePaymentRepository(
        await signIn('A'),
        profile('A'),
        DateTime.now,
      );
      final bills = await a.bills();
      final unpaid = bills.firstWhere((bill) => bill.status == 'unpaid');
      final paid = bills.firstWhere((bill) => bill.status == 'paid');
      await expectLater(
        a.start(paid.id, Method.va),
        throwsA(PaymentIssue.paid),
      );

      final created = await a.start(unpaid.id, Method.qris);
      expect(created.status, PaymentStatus.pending);
      expect(created.billId, unpaid.id);
      final same = await a.start(unpaid.id, Method.va);
      expect(same.id, created.id);
      expect((await a.check(created.id)).status, PaymentStatus.pending);
      final cancelled = await a.cancel(created.id);
      expect(cancelled.status, PaymentStatus.cancelled);
      // Repeating the action is idempotent and reports the final status.
      expect((await a.cancel(created.id)).status, PaymentStatus.cancelled);

      final b = SupabasePaymentRepository(
        await signIn('B'),
        profile('B'),
        DateTime.now,
      );
      final bBill = (await b.bills()).single;
      final bPending = (await b.history()).single;
      await expectLater(
        a.start(bBill.id, Method.va),
        throwsA(PaymentIssue.forbidden),
      );
      await expectLater(a.cancel(bPending.id), throwsA(PaymentIssue.forbidden));
    });

    test('a client without a session reads nothing', () async {
      final anonymous = SupabasePaymentRepository(
        client(),
        profile('A'),
        DateTime.now,
      );
      await expectLater(anonymous.bills(), throwsA(anything));
      await expectLater(anonymous.history(), throwsA(anything));
    });
  });
}
