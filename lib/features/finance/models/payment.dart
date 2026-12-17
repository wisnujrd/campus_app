enum Method { va, qris }

enum PaymentStatus { pending, success, failed, expired, cancelled }

/// Why a payment action was refused. The server's refusals map onto these
/// without its text: [expired] when the deadline passed first, [sandboxOff]
/// when the server does not take simulated outcomes, [unavailable] when the
/// server could not be reached or answered with an error.
enum PaymentIssue implements Exception {
  forbidden,
  paid,
  invalidTransition,
  expired,
  sandboxOff,
  unavailable,
}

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
    this.reference,
  });
  final String id, billId;
  final int amount;
  final Method method;
  final DateTime created, expires;
  final PaymentStatus status;
  final DateTime? finished;

  /// The gateway's reference, such as a virtual account number. The demo
  /// gateway has none and shows the transaction id instead.
  final String? reference;
  Payment settle(PaymentStatus result, DateTime now) => Payment(
    id,
    billId,
    amount,
    method,
    created,
    expires,
    status: result,
    finished: now,
    reference: reference,
  );
}
