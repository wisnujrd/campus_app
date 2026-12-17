import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/services/payment_gateway.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockDatabase db;
  late MockPaymentRepository repo, other;
  late DateTime now;
  const id = 'bl-5';
  setUp(() {
    db = MockDatabase();
    now = DateTime.utc(2026, 12, 15);
    final gateway = MockPaymentGateway();
    repo = MockPaymentRepository(db, 'pr-student', gateway, () => now);
    other = MockPaymentRepository(db, 'pr-st2', gateway, () => now);
  });
  test('bill access, ownership and empty history', () async {
    final payment = await repo.start(id, Method.va);
    expect(await other.bills(), isEmpty);
    expect(await other.history(), isEmpty);
    await expectLater(
      other.start(id, Method.qris),
      throwsA(PaymentIssue.forbidden),
    );
    await expectLater(other.check(payment.id), throwsA(PaymentIssue.forbidden));
    await expectLater(
      other.cancel(payment.id),
      throwsA(PaymentIssue.forbidden),
    );
  });
  test(
    'checkout uses bill amount and prevents multiple pending transactions',
    () async {
      final payment = await repo.start(id, Method.va);
      expect(payment.amount, (await repo.bills()).single.totalAmount);
      expect(payment.status, PaymentStatus.pending);
      expect(await repo.start(id, Method.qris), same(payment));
      expect(await repo.history(), hasLength(1));
    },
  );
  test('successful settlement is idempotent and updates dashboard', () async {
    final dashboard = MockDashboardRepository(db, 'pr-student');
    expect((await dashboard.studentSummary()).billDueInDays, isNotNull);
    final payment = await repo.start(id, Method.qris);
    final done = repo.simulate(payment.id, PaymentStatus.success);
    expect(repo.simulate(payment.id, PaymentStatus.success), same(done));
    expect(await repo.check(payment.id), same(done));
    expect((await repo.bills()).single.status, 'paid');
    expect((await dashboard.studentSummary()).billDueInDays, isNull);
    await expectLater(repo.start(id, Method.va), throwsA(PaymentIssue.paid));
    await expectLater(
      repo.cancel(payment.id),
      throwsA(PaymentIssue.invalidTransition),
    );
  });
  test('failure and cancellation preserve bill and allow retries', () async {
    final failed = await repo.start(id, Method.qris);
    repo.simulate(failed.id, PaymentStatus.failed);
    expect(
      () => repo.simulate(failed.id, PaymentStatus.success),
      throwsA(PaymentIssue.invalidTransition),
    );
    final retry = await repo.start(id, Method.va);
    expect(retry.id, isNot(failed.id));
    expect((await repo.cancel(retry.id)).status, PaymentStatus.cancelled);
    expect((await repo.cancel(retry.id)).status, PaymentStatus.cancelled);
    expect((await repo.history()).map((p) => p.status), [
      PaymentStatus.cancelled,
      PaymentStatus.failed,
    ]);
    expect((await repo.bills()).single.status, 'unpaid');
  });
  test('expiry at boundary forbids successful settlement', () async {
    final payment = await repo.start(id, Method.va);
    now = payment.expires;
    expect(
      () => repo.simulate(payment.id, PaymentStatus.success),
      throwsA(PaymentIssue.invalidTransition),
    );
    expect((await repo.check(payment.id)).status, PaymentStatus.expired);
    expect((await repo.bills()).single.status, 'unpaid');
    expect((await repo.start(id, Method.va)).status, PaymentStatus.pending);
  });
}
