import 'dart:io';

import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/supabase_payment_repository.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of tuition transactions through the payments Edge Function on
/// the local stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/payments_txn_local.ps1
/// creates two temporary students with bills, some with a pending
/// transaction already past its deadline, passes them in through the
/// environment, runs this file and deletes everything again. The function
/// must be served from this checkout with `supabase functions serve`;
/// KAMPUSONE_PAYTX_SANDBOX says whether it runs with PAYMENT_SANDBOX=true.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null
      ? 'Run supabase/tests/payments_txn_local.ps1'
      : false;
  final sandboxOn = env['KAMPUSONE_PAYTX_SANDBOX'] == 'on';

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
      email: env['KAMPUSONE_PAYTX_${who}_EMAIL']!,
      password: env['KAMPUSONE_PAYTX_PASSWORD']!,
    );
    return signed;
  }

  String profile(String who) => env['KAMPUSONE_PAYTX_${who}_PROFILE']!;

  SupabasePaymentRepository repo(SupabaseClient client, String who) =>
      SupabasePaymentRepository(client, profile(who), DateTime.now);

  Future<Bill> bill(SupabasePaymentRepository repo, String semester) async =>
      (await repo.bills()).singleWhere((b) => b.semesterId == semester);

  /// The function's raw answer: HTTP status and JSON body.
  Future<(int, Map<String, dynamic>)> call(
    SupabaseClient client,
    Map<String, Object?> body,
  ) async {
    try {
      final response = await client.functions.invoke('payments', body: body);
      return (response.status, Map<String, dynamic>.from(response.data as Map));
    } on FunctionException catch (e) {
      final details = e.details;
      return (
        e.status,
        details is Map
            ? Map<String, dynamic>.from(details)
            : <String, dynamic>{},
      );
    }
  }

  /// The stored row, read as the student through RLS.
  Future<Map<String, dynamic>> stored(SupabaseClient client, String id) =>
      client
          .from('payments')
          .select('status,finished_at,amount_rp,method')
          .eq('id', id)
          .single();

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
  });

  group('UKT transaksi Supabase lokal', skip: skip, () {
    test('the server reports the sandbox flag the script expects', () async {
      final a = repo(await signIn('A'), 'A');
      expect(a.transactions, isTrue);
      expect(await a.sandbox(), sandboxOn);
      final (status, body) = await call(clients.last, {'action': 'info'});
      expect(status, 200);
      expect(body, {'sandbox': sandboxOn});
    });

    test(
      'checkout takes the amount from the bill and honours the key',
      () async {
        final signed = await signIn('A');
        final a = repo(signed, 'A');
        final open = await bill(a, 'sm-5');
        final key = checkoutKey();
        // A forged amount in the request is ignored.
        final (created, first) = await call(signed, {
          'action': 'start',
          'bill_id': open.id,
          'method': 'va',
          'checkout_key': key,
          'amount_rp': 1,
        });
        expect(created, 201);
        final payment = paymentFromRow(
          Map<String, dynamic>.from(first['payment'] as Map),
          DateTime.now(),
        )!;
        expect(payment.amount, open.totalAmount);
        expect(payment.amount, 5500000);
        expect(payment.status, PaymentStatus.pending);
        expect(payment.reference, startsWith('SIM-VA-'));
        expect(
          payment.expires.difference(payment.created).inSeconds,
          closeTo(900, 5),
        );

        // The same key again: the same transaction, nothing new.
        final (replayed, second) = await call(signed, {
          'action': 'start',
          'bill_id': open.id,
          'method': 'va',
          'checkout_key': key,
        });
        expect(replayed, 200);
        expect((second['payment'] as Map)['id'], payment.id);
        // The same key for another checkout is refused.
        final (conflict, refusal) = await call(signed, {
          'action': 'start',
          'bill_id': open.id,
          'method': 'qris',
          'checkout_key': key,
        });
        expect(conflict, 409);
        expect(refusal['error'], 'idempotency_conflict');

        // A new key while the transaction is still payable reuses it.
        final reused = await a.start(open.id, Method.qris);
        expect(reused.id, payment.id);
        expect(reused.method, Method.va);
        final history = (await a.history()).where((p) => p.billId == open.id);
        expect(history.map((p) => p.id), [payment.id]);
        expect((await stored(signed, payment.id))['amount_rp'], 5500000);
      },
    );

    test('another student\'s bill and transactions are refused', () async {
      final signedB = await signIn('B');
      final b = repo(signedB, 'B');
      final billB = await bill(b, 'sm-5');
      final lapsed = (await b.history()).singleWhere(
        (p) => p.billId == billB.id,
      );
      // B's bill holds a pending transaction past its deadline: a new
      // checkout records it expired and starts another.
      final own = await b.start(billB.id, Method.va);
      expect(own.id, isNot(lapsed.id));
      expect(own.status, PaymentStatus.pending);
      final old = await stored(signedB, lapsed.id);
      expect(old['status'], 'expired');
      expect(old['finished_at'], isNotNull);

      final a = repo(await signIn('A'), 'A');
      await expectLater(
        a.start(billB.id, Method.va),
        throwsA(PaymentIssue.forbidden),
      );
      await expectLater(a.check(own.id), throwsA(PaymentIssue.forbidden));
      await expectLater(a.cancel(own.id), throwsA(PaymentIssue.forbidden));
      await expectLater(
        a.settle(own.id, PaymentStatus.success),
        throwsA(sandboxOn ? PaymentIssue.forbidden : PaymentIssue.sandboxOff),
      );
      // A asking for B's records through RLS gets nothing either.
      final prying = repo(clients.last, 'B');
      expect(await prying.bills(), isEmpty);
      expect(await prying.history(), isEmpty);

      final after = await b.check(own.id);
      expect(after.status, PaymentStatus.pending);
      expect((await bill(b, 'sm-5')).status, 'unpaid');
      expect((await b.cancel(own.id)).status, PaymentStatus.cancelled);
    });

    test('cancellation and expiry are recorded by the server', () async {
      final signedA = await signIn('A');
      final a = repo(signedA, 'A');
      final open = await bill(a, 'sm-5');
      final pending = (await a.history()).singleWhere(
        (p) => p.billId == open.id && p.status == PaymentStatus.pending,
      );
      final cancelled = await a.cancel(pending.id);
      expect(cancelled.status, PaymentStatus.cancelled);
      expect(cancelled.finished, isNotNull);
      // Cancelling again answers with the same outcome.
      expect((await a.cancel(pending.id)).status, PaymentStatus.cancelled);
      expect((await stored(signedA, pending.id))['status'], 'cancelled');

      // A pending transaction past its deadline: check records it expired.
      final semester6 = await bill(a, 'sm-6');
      final lapsed = (await a.history()).singleWhere(
        (p) => p.billId == semester6.id,
      );
      expect((await stored(signedA, lapsed.id))['status'], 'pending');
      final checked = await a.check(lapsed.id);
      expect(checked.status, PaymentStatus.expired);
      expect(checked.finished, isNotNull);
      final row = await stored(signedA, lapsed.id);
      expect(row['status'], 'expired');
      expect(row['finished_at'], isNotNull);

      // Cancelling one past its deadline is refused and recorded expired.
      final signedB = await signIn('B');
      final b = repo(signedB, 'B');
      final semester6B = await bill(b, 'sm-6');
      final late = (await b.history()).singleWhere(
        (p) => p.billId == semester6B.id,
      );
      await expectLater(b.cancel(late.id), throwsA(PaymentIssue.expired));
      expect((await stored(signedB, late.id))['status'], 'expired');
      expect((await bill(b, 'sm-6')).status, 'unpaid');
    });

    test(
      'sandbox outcomes are recorded, a success pays the bill and notifies',
      skip: sandboxOn ? null : 'Needs the function served with the sandbox',
      () async {
        final signedA = await signIn('A');
        final a = repo(signedA, 'A');
        final open = await bill(a, 'sm-5');

        final failing = await a.start(open.id, Method.qris);
        expect(failing.reference, startsWith('SIM-QRIS-'));
        final failed = await a.settle(failing.id, PaymentStatus.failed);
        expect(failed.status, PaymentStatus.failed);
        expect(failed.finished, isNotNull);
        expect((await bill(a, 'sm-5')).status, 'unpaid');

        final paying = await a.start(open.id, Method.va);
        expect(paying.id, isNot(failing.id));
        final paid = await a.settle(paying.id, PaymentStatus.success);
        expect(paid.status, PaymentStatus.success);
        final settled = await bill(a, 'sm-5');
        expect(settled.status, 'paid');
        final paidAt = await signedA
            .from('bills')
            .select('paid_at')
            .eq('id', open.id)
            .single();
        expect(paidAt['paid_at'], isNotNull);
        final notices = await signedA
            .from('notifications')
            .select('category,event_key,payload')
            .eq('entity_id', paying.id);
        expect(notices, [
          {
            'category': 'payment',
            'event_key': 'payment',
            'payload': {'status': 'success'},
          },
        ]);

        // Repeating the outcome changes nothing; another one is refused.
        expect(
          (await a.settle(paying.id, PaymentStatus.success)).status,
          PaymentStatus.success,
        );
        await expectLater(
          a.settle(paying.id, PaymentStatus.failed),
          throwsA(PaymentIssue.invalidTransition),
        );
        await expectLater(
          a.cancel(paying.id),
          throwsA(PaymentIssue.invalidTransition),
        );
        // A paid bill takes no new checkout.
        await expectLater(
          a.start(open.id, Method.va),
          throwsA(PaymentIssue.paid),
        );
        final history = (await a.history()).where((p) => p.billId == open.id);
        expect(history.map((p) => p.status), [
          PaymentStatus.success,
          PaymentStatus.failed,
          PaymentStatus.cancelled,
        ]);
      },
    );

    test(
      'simulated outcomes are refused while the sandbox is off',
      skip: sandboxOn ? 'Needs the function served without the sandbox' : null,
      () async {
        final signedA = await signIn('A');
        final a = repo(signedA, 'A');
        final open = await bill(a, 'sm-5');
        final pending = await a.start(open.id, Method.va);
        await expectLater(
          a.settle(pending.id, PaymentStatus.success),
          throwsA(PaymentIssue.sandboxOff),
        );
        expect(await a.sandbox(), isFalse);
        final (status, body) = await call(signedA, {
          'action': 'simulate',
          'payment_id': pending.id,
          'outcome': 'success',
        });
        expect(status, 403);
        expect(body, {'error': 'sandbox_disabled', 'sandbox': false});
        expect((await stored(signedA, pending.id))['status'], 'pending');
        expect((await bill(a, 'sm-5')).status, 'unpaid');
        expect((await a.cancel(pending.id)).status, PaymentStatus.cancelled);
      },
    );

    test('the client cannot write bills or payments directly', () async {
      final signed = await signIn('A');
      final a = repo(signed, 'A');
      final semester6 = await bill(a, 'sm-6');
      final pending = await a.start(semester6.id, Method.va);
      final now = DateTime.now().toUtc();
      final attempts = <Future<Object?> Function()>[
        () => signed.from('payments').insert({
          'bill_id': semester6.id,
          'amount_rp': 1,
          'method': 'va',
          'checkout_key': checkoutKey(),
          'expires_at': now.add(const Duration(minutes: 15)).toIso8601String(),
        }),
        () => signed
            .from('payments')
            .update({'status': 'success', 'finished_at': now.toIso8601String()})
            .eq('id', pending.id),
        () => signed
            .from('bills')
            .update({'paid_at': now.toIso8601String()})
            .eq('id', semester6.id),
        () => signed.rpc<Object?>(
          'apply_verified_payment',
          params: {
            'target_payment': pending.id,
            'event_key': 'client-forged',
            'outcome': 'success',
          },
        ),
      ];
      for (final attempt in attempts) {
        await expectLater(attempt(), throwsA(isA<PostgrestException>()));
      }
      expect((await stored(signed, pending.id))['status'], 'pending');
      expect((await bill(a, 'sm-6')).status, 'unpaid');
      final history = (await a.history()).where(
        (p) => p.billId == semester6.id,
      );
      expect(history.map((p) => p.status), [
        PaymentStatus.pending,
        PaymentStatus.expired,
      ]);
      expect((await a.cancel(pending.id)).status, PaymentStatus.cancelled);
    });

    test(
      'calls without a session or by an inactive student are refused',
      () async {
        // Without a session the gateway passes the publishable key on, and the
        // function refuses it because Auth knows no user behind it.
        final anonymous = client();
        final (status, body) = await call(anonymous, {'action': 'info'});
        expect(status, 401);
        expect(body['error'], 'unauthorized');
        final signedA = await signIn('A');
        final semester6 = await bill(repo(signedA, 'A'), 'sm-6');
        await expectLater(
          repo(anonymous, 'A').start(semester6.id, Method.va),
          throwsA(PaymentIssue.forbidden),
        );

        // C can sign in, but an inactive profile sees nothing through RLS
        // and the function refuses to start a checkout even for C's own bill.
        final signedC = await signIn('C');
        final c = repo(signedC, 'C');
        final (refused, reason) = await call(signedC, {'action': 'info'});
        expect(refused, 403);
        expect(reason['error'], 'forbidden');
        expect(await c.bills(), isEmpty);
        await expectLater(
          c.start(env['KAMPUSONE_PAYTX_C_BILL']!, Method.va),
          throwsA(PaymentIssue.forbidden),
        );
        expect(
          (await repo(signedA, 'A').history()).where(
            (p) =>
                p.billId == semester6.id && p.status == PaymentStatus.pending,
          ),
          isEmpty,
        );
      },
    );
  });
}
