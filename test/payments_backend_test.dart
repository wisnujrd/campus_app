import 'package:campus_app/core/errors/feature_unavailable.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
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
import 'package:supabase_flutter/supabase_flutter.dart';

const _student = '00000000-0000-4000-8000-0000000000a1';
const _bill = '00000000-0000-4000-8000-0000000000b1';
const _paidBill = '00000000-0000-4000-8000-0000000000b2';
final _now = DateTime.utc(2026, 12, 17, 3);

Map<String, dynamic> _billRow({
  String id = _bill,
  String? paid,
  Object? semester = const {'code': 'sm-5'},
  Object amount = 5500000,
}) => {
  'id': id,
  'student_id': _student,
  'semester_id': '00000000-0000-4000-8000-000000000013',
  'amount_rp': amount,
  'due_on': '2026-12-20',
  'paid_at': paid,
  'semesters': semester,
};

Map<String, dynamic> _paymentRow({
  String id = 'c0ffee00-0000-4000-8000-000000000001',
  String bill = _bill,
  String method = 'va',
  String status = 'pending',
  String created = '2026-12-17T02:50:00+00:00',
  String expires = '2026-12-17T03:05:00+00:00',
  String? finished,
}) => {
  'id': id,
  'bill_id': bill,
  'amount_rp': 5500000,
  'method': method,
  'status': status,
  'created_at': created,
  'expires_at': expires,
  'finished_at': finished,
  'bills': {'student_id': _student},
};

class _Account implements AuthRepository {
  @override
  Future<AuthAccount> signIn(String email, String password) async => (
    profileId: _student,
    role: UserRole.student,
    profile: const Profile(_student, 'Budi', 'budi@x.test'),
  );

  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

/// Server-shaped bills and transactions from a repository that cannot take
/// transactions.
class _FakePayments implements PaymentRepository {
  _FakePayments(this.rows, this.payments);
  final List<Bill> rows;
  final List<Payment> payments;
  Object? error;
  int loads = 0;

  @override
  bool get transactions => false;

  @override
  Future<List<Bill>> bills() async {
    loads++;
    if (error case final error?) throw error;
    return rows;
  }

  @override
  Future<List<Payment>> history() async => payments;

  @override
  Future<Payment> start(String billId, Method method) =>
      throw FeatureUnavailable('payment-transactions');

  @override
  Future<Payment> check(String id) =>
      throw FeatureUnavailable('payment-transactions');

  @override
  Future<Payment> cancel(String id) =>
      throw FeatureUnavailable('payment-transactions');

  @override
  Future<bool> sandbox() async => false;

  @override
  Future<Payment> settle(String id, PaymentStatus outcome) =>
      throw FeatureUnavailable('payment-transactions');
}

_FakePayments _server() => _FakePayments(
  [
    billFromRow(_billRow())!,
    billFromRow(_billRow(id: _paidBill, paid: '2026-12-14T02:00:00+00:00'))!,
  ],
  [
    // Past its deadline: no longer payable, though the server says pending.
    paymentFromRow(
      _paymentRow(
        created: '2026-12-17T02:00:00+00:00',
        expires: '2026-12-17T02:15:00+00:00',
      ),
      _now,
    )!,
    paymentFromRow(
      _paymentRow(
        id: 'c0ffee00-0000-4000-8000-000000000002',
        bill: _paidBill,
        status: 'success',
        created: '2026-12-14T01:50:00+00:00',
        expires: '2026-12-14T02:05:00+00:00',
        finished: '2026-12-14T02:00:00+00:00',
      ),
      _now,
    )!,
  ],
);

void main() {
  group('billFromRow', () {
    test('keeps the semester code, amount, due date and payment state', () {
      final bill = billFromRow(_billRow())!;
      expect(bill.id, _bill);
      expect(bill.studentId, _student);
      expect(bill.semesterId, 'sm-5');
      expect(bill.totalAmount, 5500000);
      expect(bill.dueDate, DateTime(2026, 12, 20));
      expect(bill.status, 'unpaid');
      expect(
        billFromRow(_billRow(paid: '2026-12-14T02:00:00+00:00'))!.status,
        'paid',
      );
    });

    test('falls back to the semester id and skips broken rows', () {
      expect(
        billFromRow(_billRow(semester: null))!.semesterId,
        '00000000-0000-4000-8000-000000000013',
      );
      expect(billFromRow(_billRow(amount: 'x')), isNull);
    });
  });

  group('paymentFromRow', () {
    test('maps method, status and local times', () {
      final payment = paymentFromRow(
        _paymentRow(
          method: 'qris',
          status: 'success',
          finished: '2026-12-17T03:00:00+00:00',
        ),
        _now,
      )!;
      expect(payment.billId, _bill);
      expect(payment.amount, 5500000);
      expect(payment.method, Method.qris);
      expect(payment.status, PaymentStatus.success);
      expect(payment.created, DateTime.utc(2026, 12, 17, 2, 50).toLocal());
      expect(payment.finished, DateTime.utc(2026, 12, 17, 3).toLocal());
    });

    test('a pending transaction past its deadline reads as expired', () {
      expect(
        paymentFromRow(_paymentRow(), _now)!.status,
        PaymentStatus.pending,
      );
      final late = paymentFromRow(
        _paymentRow(),
        DateTime.utc(2026, 12, 17, 3, 5),
      )!;
      expect(late.status, PaymentStatus.expired);
      expect(late.finished, isNull);
    });

    test('unknown methods and statuses are skipped', () {
      expect(paymentFromRow(_paymentRow(method: 'card'), _now), isNull);
      expect(paymentFromRow(_paymentRow(status: 'refunded'), _now), isNull);
    });
  });

  test('the server repository takes transactions through the server', () async {
    final client = SupabaseClient(
      'http://127.0.0.1:9',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    final repo = SupabasePaymentRepository(client, _student, () => _now);
    expect(repo.transactions, isTrue);
    // Nothing answers on port 9: the sandbox stays off and the actions fail
    // without any server text.
    expect(await repo.sandbox(), isFalse);
    await expectLater(repo.check('x'), throwsA(PaymentIssue.unavailable));
  });

  group('page with server bills', () {
    Future<_FakePayments> pump(
      WidgetTester tester,
      Widget page, {
      _FakePayments? fake,
      Locale locale = const Locale('id'),
    }) async {
      final payments = fake ?? _server();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_Account()),
          paymentRepositoryProvider.overrideWithValue(payments),
          paymentClockProvider.overrideWithValue(() => _now),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).signIn('e', 'p');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: page),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return payments;
    }

    testWidgets('shows bills and history without payment controls', (
      tester,
    ) async {
      await pump(tester, const PaymentPage());
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          'Tagihan dari data kampus. Pembayaran online belum terhubung ke server.',
        ),
        findsOneWidget,
      );
      expect(find.text('Detail tagihan · Semester 5'), findsNWidgets(2));
      expect(find.text('Belum lunas'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Bayar'), findsNothing);
      expect(find.textContaining('Kedaluwarsa ·'), findsOneWidget);
      expect(find.textContaining('Berhasil ·'), findsOneWidget);
      for (final demo in ['Simulasikan berhasil', 'Batalkan transaksi']) {
        expect(find.text(demo), findsNothing);
      }
      await tester.tap(find.textContaining('Kedaluwarsa ·'));
      await tester.pumpAndSettle();
      expect(
        find.text('Virtual Account simulasi · Semester 5'),
        findsOneWidget,
      );
      expect(find.textContaining(_bill), findsNothing);
      expect(find.text('Periksa status'), findsNothing);
    });

    testWidgets('the tuition link shows the open bill', (tester) async {
      await pump(tester, const TuitionLink());
      expect(find.textContaining('Belum lunas'), findsOneWidget);
      expect(find.textContaining('5.500.000'), findsOneWidget);
    });

    testWidgets('the tuition link hides while bills cannot be read', (
      tester,
    ) async {
      await pump(
        tester,
        const TuitionLink(),
        fake: _server()..error = Exception('offline'),
      );
      expect(find.text('Pembayaran UKT'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed load shows a generic message and retries', (
      tester,
    ) async {
      final fake = _server()..error = Exception('timeout 10.0.0.1');
      await pump(tester, const PaymentPage(), fake: fake);
      expect(find.text('Data tidak dapat dimuat.'), findsOneWidget);
      expect(find.textContaining('timeout'), findsNothing);
      fake.error = null;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum lunas'), findsOneWidget);
      expect(fake.loads, 2);
    });

    testWidgets('English labels', (tester) async {
      await pump(tester, const PaymentPage(), locale: const Locale('en'));
      expect(
        find.text(
          'Bills from campus records. Online payment is not connected to the server yet.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Semester 5'), findsNWidgets(2));
    });
  });
}
