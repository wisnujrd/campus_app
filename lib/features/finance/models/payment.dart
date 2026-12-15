enum Method { va, qris }

enum PaymentStatus { pending, success, failed, expired, cancelled }

enum PaymentIssue implements Exception { forbidden, paid, invalidTransition }

class Payment {
  const Payment(
    this.id,
    this.billId,
    this.amount,
    this.method,
    this.created,
    this.expires, {
    this.status = PaymentStatus.pending,
    this.finished,
  });
  final String id, billId;
  final int amount;
  final Method method;
  final DateTime created, expires;
  final PaymentStatus status;
  final DateTime? finished;
  Payment settle(PaymentStatus result, DateTime now) => Payment(
    id,
    billId,
    amount,
    method,
    created,
    expires,
    status: result,
    finished: now,
  );
}
