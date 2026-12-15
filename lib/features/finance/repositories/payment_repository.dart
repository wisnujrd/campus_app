import '../../notifications/models/campus_notice.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../models/payment.dart';
import '../services/payment_gateway.dart';

abstract interface class PaymentRepository {
  List<Bill> bills();
  List<Payment> history();
  Payment start(String billId, Method method);
  Payment check(String id);
  Payment cancel(String id);
}

class MockPaymentRepository implements PaymentRepository {
  MockPaymentRepository(this.db, this.profile, this.gateway, this.clock);
  final MockDatabase db;
  final String profile;
  final PaymentGateway gateway;
  final DateTime Function() clock;

  @override
  List<Bill> bills() {
    final student = db.students
        .where((s) => s.profileId == profile)
        .firstOrNull;
    if (student == null) throw PaymentIssue.forbidden;
    return db.bills.where((b) => b.studentId == student.id).toList();
  }

  Bill _bill(String id) =>
      bills().where((b) => b.id == id).firstOrNull ??
      (throw PaymentIssue.forbidden);
  Payment _payment(String id) {
    final payment =
        db.payments.where((p) => p.id == id).firstOrNull ??
        (throw PaymentIssue.forbidden);
    _bill(payment.billId);
    return payment;
  }

  @override
  List<Payment> history() {
    final ids = bills().map((b) => b.id).toSet();
    return [
      for (final p in db.payments.reversed.toList())
        if (ids.contains(p.billId)) check(p.id),
    ];
  }

  @override
  Payment start(String billId, Method method) {
    final bill = _bill(billId);
    if (bill.status == 'paid') throw PaymentIssue.paid;
    for (final p in db.payments.where((p) => p.billId == billId).toList()) {
      final current = check(p.id);
      if (current.status == PaymentStatus.success) throw PaymentIssue.paid;
      if (current.status == PaymentStatus.pending) return current;
    }
    final payment = gateway.create(billId, bill.totalAmount, method, clock());
    db.payments.add(payment);
    return payment;
  }

  @override
  Payment check(String id) {
    final p = _payment(id);
    if (p.status != PaymentStatus.pending) return p;
    final now = clock();
    final status = !now.isBefore(p.expires)
        ? PaymentStatus.expired
        : gateway.check(p, now);
    return status == PaymentStatus.pending ? p : _finish(p, status, now);
  }

  @override
  Payment cancel(String id) => simulate(id, PaymentStatus.cancelled);

  Payment simulate(String id, PaymentStatus status) {
    final p = check(id);
    if (p.status == status) return p;
    if (p.status != PaymentStatus.pending ||
        ![
          PaymentStatus.success,
          PaymentStatus.failed,
          PaymentStatus.cancelled,
        ].contains(status)) {
      throw PaymentIssue.invalidTransition;
    }
    return _finish(p, status, clock());
  }

  Payment _finish(Payment p, PaymentStatus status, DateTime now) {
    final bill = _bill(p.billId);
    if (status == PaymentStatus.success) {
      if (bill.status == 'paid' || bill.totalAmount != p.amount) {
        throw PaymentIssue.paid;
      }
      db.bills[db.bills.indexOf(bill)] = Bill(
        bill.id,
        bill.studentId,
        bill.semesterId,
        bill.totalAmount,
        bill.dueDate,
        'paid',
      );
    }
    final next = p.settle(status, now);
    db.payments[db.payments.indexOf(p)] = next;
    db.notify(
      profile,
      NoticeKind.payment,
      NoticeEvent.payment,
      next.id,
      '/finance',
      status.name,
      now,
    );
    return next;
  }
}
