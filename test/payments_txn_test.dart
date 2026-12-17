import 'dart:async';
import 'dart:convert';

import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/pages/payment_page.dart';
import 'package:campus_app/features/finance/providers/payment_providers.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/repositories/supabase_payment_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _student = '00000000-0000-4000-8000-0000000000a1';
const _bill = '00000000-0000-4000-8000-0000000000b1';
const _payment = 'c0ffee00-0000-4000-8000-000000000001';
const _key = '6f1b7a52-3c1e-4d8a-9b2f-0a1b2c3d4e5f';
final _now = DateTime.utc(2026, 12, 17, 3);

/// A transaction as the payments function returns it.
Map<String, Object?> _row({
  String status = 'pending',
  String method = 'va',
  String? finished,
}) => {
  'id': _payment,
  'bill_id': _bill,
  'amount_rp': 5500000,
  'method': method,
  'status': status,
  'gateway_reference': 'SIM-VA-12345678901234567890',
  'created_at': '2026-12-17T02:58:00+00:00',
  'expires_at': '2026-12-17T03:13:00+00:00',
  'finished_at': finished,
};

http.Response _json(int status, Map<String, Object?> body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// The server repository against a fake payments function. Every request
/// body is kept in [sent].
SupabasePaymentRepository _repo(
  List<Map<String, dynamic>> sent,
  FutureOr<http.Response> Function(Map<String, dynamic> body) reply,
) {
  final client = SupabaseClient(
    'http://kampusone.test',
    'test-key',
    httpClient: MockClient((request) async {
      expect(request.url.path, '/functions/v1/payments');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      sent.add(body);
      return reply(body);
    }),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  addTearDown(client.dispose);
  return SupabasePaymentRepository(
    client,
    _student,
    () => _now,
    newKey: () => _key,
  );
}

/// A server-like gateway for the page: one open bill, transactions with a
/// 15-minute deadline and a sandbox that can be switched off.
class _Gateway implements PaymentRepository {
  _Gateway(this.clock);
  final DateTime Function() clock;
  bool sandboxOn = true;
  bool paid = false;

  /// The next action fails with this.
  PaymentIssue? refuse;
  final payments = <Payment>[];
  final calls = <String>[];

  @override
  bool get transactions => true;

  @override
  Future<List<Bill>> bills() async => [
    Bill(
      _bill,
      _student,
      'sm-5',
      5500000,
      DateTime(2026, 12, 20),
      paid ? 'paid' : 'unpaid',
    ),
  ];

  /// Like the server rows: a lapsed pending transaction reads as expired.
  @override
  Future<List<Payment>> history() async {
    final now = clock();
    return [
      for (final p in payments.reversed)
        p.status == PaymentStatus.pending && !now.isBefore(p.expires)
            ? Payment(
                p.id,
                p.billId,
                p.amount,
                p.method,
                p.created,
                p.expires,
                status: PaymentStatus.expired,
                reference: p.reference,
              )
            : p,
    ];
  }

  void _refusal() {
    if (refuse case final issue?) {
      refuse = null;
      throw issue;
    }
  }

  @override
  Future<Payment> start(String billId, Method method) async {
    calls.add('start ${method.name}');
    _refusal();
    if (paid) throw PaymentIssue.paid;
    final now = clock();
    for (final p in payments) {
      if (p.status == PaymentStatus.pending && now.isBefore(p.expires)) {
        return p;
      }
    }
    final n = payments.length + 1;
    final payment = Payment(
      'tx-$n',
      billId,
      5500000,
      method,
      now,
      now.add(const Duration(minutes: 15)),
      reference: method == Method.va
          ? 'SIM-VA-0000000000000000000$n'
          : 'SIM-QRIS-0000000000000000000$n',
    );
    payments.add(payment);
    return payment;
  }

  int _index(String id) => payments.indexWhere((p) => p.id == id);

  @override
  Future<Payment> check(String id) async {
    calls.add('check $id');
    _refusal();
    final i = _index(id);
    final p = payments[i];
    if (p.status == PaymentStatus.pending && !clock().isBefore(p.expires)) {
      return payments[i] = p.settle(PaymentStatus.expired, clock());
    }
    return p;
  }

  Payment _finish(String id, PaymentStatus outcome) {
    final i = _index(id);
    final p = payments[i];
    if (p.status == outcome) return p;
    if (p.status != PaymentStatus.pending) throw PaymentIssue.invalidTransition;
    if (!clock().isBefore(p.expires)) {
      payments[i] = p.settle(PaymentStatus.expired, clock());
      throw PaymentIssue.expired;
    }
    if (outcome == PaymentStatus.success) paid = true;
    return payments[i] = p.settle(outcome, clock());
  }

  @override
  Future<Payment> cancel(String id) async {
    calls.add('cancel $id');
    _refusal();
    return _finish(id, PaymentStatus.cancelled);
  }

  @override
  Future<bool> sandbox() async => sandboxOn;

  @override
  Future<Payment> settle(String id, PaymentStatus outcome) async {
    calls.add('settle $id ${outcome.name}');
    _refusal();
    if (!sandboxOn) throw PaymentIssue.sandboxOff;
    return _finish(id, outcome);
  }
}

/// A session already signed in as a student, without a backend round trip.
class _SignedInStudent extends SessionNotifier {
  @override
  UserRole? build() => UserRole.student;
}

void main() {
  group('paymentIssueFor', () {
    test('reads the status and the function code, never the text', () {
      final cases = <(int, Object?), PaymentIssue>{
        (401, {'code': 'UNAUTHORIZED_NO_AUTH_HEADER'}): PaymentIssue.forbidden,
        (401, {'error': 'unauthorized', 'sandbox': true}):
            PaymentIssue.forbidden,
        (403, {'error': 'forbidden', 'sandbox': true}): PaymentIssue.forbidden,
        (403, {'error': 'sandbox_disabled', 'sandbox': false}):
            PaymentIssue.sandboxOff,
        (404, {'error': 'not_found', 'sandbox': true}): PaymentIssue.forbidden,
        (409, {'error': 'bill_paid', 'sandbox': true}): PaymentIssue.paid,
        (409, {'error': 'payment_expired', 'sandbox': true}):
            PaymentIssue.expired,
        (409, {'error': 'payment_final', 'sandbox': true}):
            PaymentIssue.invalidTransition,
        (409, {'error': 'idempotency_conflict', 'sandbox': true}):
            PaymentIssue.invalidTransition,
        (400, {'error': 'invalid_request', 'sandbox': true}):
            PaymentIssue.unavailable,
        (500, {'error': 'server_error', 'sandbox': true}):
            PaymentIssue.unavailable,
        (502, 'Bad gateway from 10.0.0.1'): PaymentIssue.unavailable,
        (0, null): PaymentIssue.unavailable,
      };
      cases.forEach((reply, issue) {
        expect(paymentIssueFor(reply.$1, reply.$2), issue, reason: '$reply');
      });
    });
  });

  test('paymentFromRow keeps the gateway reference of a function reply', () {
    final payment = paymentFromRow(_row(), _now)!;
    expect(payment.id, _payment);
    expect(payment.reference, 'SIM-VA-12345678901234567890');
    expect(payment.expires, DateTime.utc(2026, 12, 17, 3, 13).toLocal());
    expect(
      payment.settle(PaymentStatus.success, _now).reference,
      payment.reference,
    );
    expect(
      paymentFromRow({..._row(), 'gateway_reference': null}, _now)!.reference,
      isNull,
    );
    expect(paymentFromRow({..._row(), 'id': null}, _now), isNull);
  });

  test('checkout keys are random version 4 UUIDs', () {
    final keys = {for (var i = 0; i < 50; i++) checkoutKey()};
    expect(keys, hasLength(50));
    for (final key in keys) {
      expect(
        key,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    }
  });

  group('server repository with a fake function', () {
    test('start names the bill, method and key, never an amount', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(
        sent,
        (_) => _json(201, {'payment': _row(), 'sandbox': true}),
      );
      final payment = await repo.start(_bill, Method.va);
      expect(sent.single, {
        'action': 'start',
        'bill_id': _bill,
        'method': 'va',
        'checkout_key': _key,
      });
      expect(payment.status, PaymentStatus.pending);
      expect(payment.amount, 5500000);
      expect(payment.reference, 'SIM-VA-12345678901234567890');
      expect(payment.created, DateTime.utc(2026, 12, 17, 2, 58).toLocal());
      expect(payment.expires.difference(payment.created).inMinutes, 15);
      // The reply said the sandbox is on: no extra request to ask.
      expect(await repo.sandbox(), isTrue);
      expect(sent, hasLength(1));
    });

    test('a lost reply is sent again with the same checkout key', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(sent, (body) {
        if (sent.length == 1) throw http.ClientException('connection reset');
        return _json(200, {'payment': _row(), 'sandbox': false});
      });
      expect((await repo.start(_bill, Method.qris)).id, _payment);
      expect(sent, hasLength(2));
      expect(sent.map((b) => b['checkout_key']).toSet(), {_key});
      expect(await repo.sandbox(), isFalse);
    });

    test('other actions are not repeated after a lost reply', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(sent, (_) => throw http.ClientException('offline'));
      await expectLater(
        repo.check(_payment),
        throwsA(PaymentIssue.unavailable),
      );
      expect(sent, hasLength(1));
    });

    test('check, cancel and settle name the transaction', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(sent, (body) {
        final status = switch (body['action']) {
          'cancel' => 'cancelled',
          'simulate' => body['outcome'],
          _ => 'pending',
        };
        return _json(200, {
          'payment': _row(
            status: status as String,
            finished: status == 'pending' ? null : '2026-12-17T03:00:00+00:00',
          ),
          'sandbox': true,
        });
      });
      expect((await repo.check(_payment)).status, PaymentStatus.pending);
      expect((await repo.cancel(_payment)).status, PaymentStatus.cancelled);
      final paid = await repo.settle(_payment, PaymentStatus.success);
      expect(paid.status, PaymentStatus.success);
      expect(paid.finished, DateTime.utc(2026, 12, 17, 3).toLocal());
      expect(
        (await repo.settle(_payment, PaymentStatus.failed)).status,
        PaymentStatus.failed,
      );
      expect(sent, [
        {'action': 'check', 'payment_id': _payment},
        {'action': 'cancel', 'payment_id': _payment},
        {'action': 'simulate', 'payment_id': _payment, 'outcome': 'success'},
        {'action': 'simulate', 'payment_id': _payment, 'outcome': 'failed'},
      ]);
      // Only success or failure can be simulated, refused before any request.
      for (final outcome in [
        PaymentStatus.pending,
        PaymentStatus.cancelled,
        PaymentStatus.expired,
      ]) {
        await expectLater(
          repo.settle(_payment, outcome),
          throwsA(PaymentIssue.invalidTransition),
        );
      }
      expect(sent, hasLength(4));
    });

    test('refusals become issues without the server text', () async {
      final replies = <http.Response, PaymentIssue>{
        _json(404, {'error': 'not_found', 'sandbox': true}):
            PaymentIssue.forbidden,
        _json(409, {'error': 'bill_paid', 'sandbox': true}): PaymentIssue.paid,
        _json(409, {'error': 'payment_expired', 'sandbox': true}):
            PaymentIssue.expired,
        _json(409, {'error': 'payment_final', 'sandbox': true}):
            PaymentIssue.invalidTransition,
        _json(401, {'code': 'UNAUTHORIZED_INVALID_JWT_FORMAT'}):
            PaymentIssue.forbidden,
        _json(500, {'error': 'server_error', 'sandbox': true}):
            PaymentIssue.unavailable,
        http.Response('upstream timeout at 10.0.0.1', 504):
            PaymentIssue.unavailable,
      };
      for (final MapEntry(key: reply, value: issue) in replies.entries) {
        final repo = _repo([], (_) => reply);
        Object? error;
        try {
          await repo.start(_bill, Method.va);
        } catch (e) {
          error = e;
        }
        expect(error, issue, reason: reply.body);
        expect('$error', isNot(contains('10.0.0.1')));
      }
    });

    test('a sandbox refusal hides the sandbox from then on', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(
        sent,
        (_) => _json(403, {'error': 'sandbox_disabled', 'sandbox': false}),
      );
      await expectLater(
        repo.settle(_payment, PaymentStatus.success),
        throwsA(PaymentIssue.sandboxOff),
      );
      expect(await repo.sandbox(), isFalse);
      expect(sent, hasLength(1));
    });

    test('replies the app cannot read are unavailable', () async {
      for (final reply in [
        _json(200, {'payment': _row(status: 'refunded'), 'sandbox': true}),
        _json(200, {'payment': _row(method: 'card'), 'sandbox': true}),
        _json(200, {'sandbox': true}),
        http.Response('ok', 200),
      ]) {
        final repo = _repo([], (_) => reply);
        await expectLater(
          repo.check(_payment),
          throwsA(PaymentIssue.unavailable),
          reason: reply.body,
        );
      }
    });

    test('the sandbox flag is asked for once', () async {
      final sent = <Map<String, dynamic>>[];
      final repo = _repo(sent, (_) => _json(200, {'sandbox': true}));
      expect(await repo.sandbox(), isTrue);
      expect(await repo.sandbox(), isTrue);
      expect(sent, [
        {'action': 'info'},
      ]);
      final failing = _repo([], (_) => _json(403, {'error': 'forbidden'}));
      expect(await failing.sandbox(), isFalse);
    });

    test('the provider calls the function with the injected client', () async {
      final urls = <Uri>[];
      final client = SupabaseClient(
        'http://kampusone.test',
        'test-key',
        httpClient: MockClient((request) async {
          urls.add(request.url);
          return _json(200, {'sandbox': true});
        }),
      );
      addTearDown(client.dispose);
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          sessionProvider.overrideWith(_SignedInStudent.new),
          currentProfileProvider.overrideWithValue(
            const Profile(_student, 'Budi', 'budi@x.test'),
          ),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      final repo = container.read(paymentRepositoryProvider);
      expect(repo, isA<SupabasePaymentRepository>());
      expect(await repo.sandbox(), isTrue);
      expect(urls, [Uri.parse('http://kampusone.test/functions/v1/payments')]);
    });
  });

  group('page with server transactions', () {
    late DateTime now;
    setUp(() => now = DateTime(2026, 12, 17, 10));

    Future<_Gateway> pump(
      WidgetTester tester, {
      _Gateway? gateway,
      Locale locale = const Locale('id'),
    }) async {
      final fake = gateway ?? _Gateway(() => now);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            paymentRepositoryProvider.overrideWithValue(fake),
            paymentClockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: PaymentPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return fake;
    }

    Future<void> tap(WidgetTester tester, Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> confirm(WidgetTester tester) => tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );

    Future<void> pay(WidgetTester tester, String label) async {
      await tap(tester, find.widgetWithText(FilledButton, label));
      await confirm(tester);
    }

    testWidgets('pays, counts down from the server deadline and settles '
        'through the sandbox', (tester) async {
      final gateway = await pump(tester);
      expect(
        find.text(
          'Tagihan dan transaksi dari server kampus. Gateway masih simulasi, '
          'tanpa uang sungguhan.',
        ),
        findsOneWidget,
      );
      expect(find.text('Belum lunas'), findsOneWidget);
      await pay(tester, 'Bayar');
      expect(gateway.calls, ['start va']);
      expect(find.textContaining('Menunggu pembayaran ·'), findsOneWidget);
      expect(find.text('SIM-VA-00000000000000000001'), findsOneWidget);
      expect(
        find.text(
          'Nomor VA simulasi dari server. Nomor ini tidak dapat menerima '
          'transfer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Sisa sesi · 15:00'), findsOneWidget);
      // A pending transaction hides the pay button of its bill.
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsNothing);
      expect(find.text('Periksa status'), findsOneWidget);
      expect(find.text('Batalkan transaksi'), findsOneWidget);
      expect(
        find.text(
          'Sandbox server aktif. Tombol berikut hanya menyimulasikan hasil '
          'gateway.',
        ),
        findsOneWidget,
      );
      expect(find.text('Simulasikan berhasil'), findsNothing);

      now = now.add(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Sisa sesi · 13:59'), findsOneWidget);

      await tap(tester, find.text('Periksa status'));
      expect(gateway.calls.last, 'check tx-1');
      expect(find.textContaining('Menunggu pembayaran ·'), findsOneWidget);

      await tap(tester, find.text('Sandbox: bayar berhasil'));
      expect(gateway.calls.last, 'settle tx-1 success');
      expect(find.textContaining('Berhasil ·'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('Sisa sesi · 13:59'), findsNothing);
      if (find.text('Bukti pembayaran simulasi').evaluate().isEmpty) {
        await tap(tester, find.textContaining('Berhasil ·'));
      }
      expect(find.text('Bukti pembayaran simulasi'), findsOneWidget);
      expect(find.text('SIM-VA-00000000000000000001'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a simulated failure keeps the bill open', (tester) async {
      final gateway = await pump(tester);
      await pay(tester, 'Bayar');
      await tap(tester, find.text('Sandbox: bayar gagal'));
      expect(gateway.calls.last, 'settle tx-1 failed');
      expect(find.textContaining('Gagal ·'), findsOneWidget);
      expect(find.text('Belum lunas'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsOneWidget);
    });

    testWidgets('no sandbox controls while the server has no sandbox', (
      tester,
    ) async {
      final gateway = await pump(
        tester,
        gateway: _Gateway(() => now)..sandboxOn = false,
      );
      await pay(tester, 'Bayar');
      expect(gateway.calls, ['start va']);
      expect(find.textContaining('Menunggu pembayaran ·'), findsOneWidget);
      expect(find.text('Periksa status'), findsOneWidget);
      expect(find.text('Batalkan transaksi'), findsOneWidget);
      for (final hidden in [
        'Sandbox: bayar berhasil',
        'Sandbox: bayar gagal',
        'Simulasikan berhasil',
        'Simulasikan gagal',
      ]) {
        expect(find.text(hidden), findsNothing);
      }
      expect(find.textContaining('Sandbox server aktif'), findsNothing);
    });

    testWidgets('a QRIS checkout can be cancelled after confirming', (
      tester,
    ) async {
      final gateway = await pump(tester);
      await tap(tester, find.byType(DropdownButtonFormField<Method>));
      await tap(tester, find.text('QRIS simulasi').last);
      await pay(tester, 'Bayar');
      expect(gateway.calls, ['start qris']);
      expect(find.text('SIM-QRIS-00000000000000000001'), findsOneWidget);
      expect(
        find.text('QRIS simulasi dari server, tanpa kode yang dapat dibayar.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Batalkan transaksi'));
      expect(find.text('Batalkan transaksi ini?'), findsOneWidget);
      await confirm(tester);
      expect(gateway.calls.last, 'cancel tx-1');
      expect(find.textContaining('Dibatalkan ·'), findsOneWidget);
      expect(find.text('Batalkan transaksi'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsOneWidget);
    });

    testWidgets('a lapsed checkout is recorded expired by the gateway', (
      tester,
    ) async {
      final gateway = await pump(tester);
      await pay(tester, 'Bayar');
      now = gateway.payments.single.expires;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(gateway.calls, ['start va', 'check tx-1']);
      expect(gateway.payments.single.status, PaymentStatus.expired);
      expect(gateway.payments.single.finished, isNotNull);
      expect(find.textContaining('Kedaluwarsa ·'), findsOneWidget);
      expect(find.text('Batalkan transaksi'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsOneWidget);
    });

    testWidgets('a checkout that lapsed while away is recorded on open', (
      tester,
    ) async {
      final gateway = _Gateway(() => now)
        ..payments.add(
          Payment(
            'tx-old',
            _bill,
            5500000,
            Method.va,
            now.subtract(const Duration(minutes: 30)),
            now.subtract(const Duration(minutes: 15)),
            reference: 'SIM-VA-00000000000000000009',
          ),
        );
      await pump(tester, gateway: gateway);
      expect(gateway.calls, ['check tx-old']);
      expect(gateway.payments.single.status, PaymentStatus.expired);
      expect(find.textContaining('Kedaluwarsa ·'), findsOneWidget);
      expect(gateway.calls, hasLength(1));
    });

    testWidgets('refusals show a message, never the server text', (
      tester,
    ) async {
      final gateway = await pump(tester);
      gateway.refuse = PaymentIssue.unavailable;
      await pay(tester, 'Bayar');
      expect(find.text('Tindakan gagal. Coba lagi.'), findsOneWidget);
      expect(gateway.payments, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await pay(tester, 'Bayar');
      expect(find.text('Sandbox: bayar berhasil'), findsOneWidget);
      // The server switched its sandbox off meanwhile.
      gateway.sandboxOn = false;
      await tap(tester, find.text('Sandbox: bayar berhasil'));
      expect(
        find.text('Sandbox pembayaran tidak aktif di server.'),
        findsOneWidget,
      );
      expect(find.text('Sandbox: bayar berhasil'), findsNothing);
      expect(find.textContaining('Menunggu pembayaran ·'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('English labels', (tester) async {
      await pump(tester, locale: const Locale('en'));
      expect(
        find.text(
          'Bills and transactions from the campus server. The gateway is '
          'still simulated; no real money moves.',
        ),
        findsOneWidget,
      );
      expect(find.text('Simulated virtual account'), findsWidgets);
      await tap(tester, find.widgetWithText(FilledButton, 'Pay'));
      expect(find.text('Create a simulated transaction?'), findsOneWidget);
      await confirm(tester);
      expect(find.textContaining('Pending ·'), findsOneWidget);
      expect(
        find.textContaining('Simulated virtual account ·'),
        findsOneWidget,
      );
      expect(find.text('Session remaining · 15:00'), findsOneWidget);
      expect(
        find.text(
          'Simulated VA number from the server. It cannot receive transfers.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'The server sandbox is on. These buttons only simulate the gateway '
          'result.',
        ),
        findsOneWidget,
      );
      expect(find.text('Check status'), findsOneWidget);
      expect(find.text('Cancel transaction'), findsOneWidget);
      expect(find.text('Sandbox: payment fails'), findsOneWidget);
      await tap(tester, find.text('Sandbox: payment succeeds'));
      expect(find.textContaining('Successful ·'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      if (find.text('Simulated payment receipt').evaluate().isEmpty) {
        await tap(tester, find.textContaining('Successful ·'));
      }
      expect(find.text('Simulated payment receipt'), findsOneWidget);
      expect(
        find.textContaining(RegExp('demo', caseSensitive: false)),
        findsNothing,
      );
    });
  });
}
