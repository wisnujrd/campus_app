import '../models/payment.dart';

abstract interface class PaymentGateway {
  Payment create(String billId, int amount, Method method, DateTime now);
  PaymentStatus check(Payment payment, DateTime now);
}

class MockPaymentGateway implements PaymentGateway {
  int _sequence = 0;
  @override
  Payment create(String billId, int amount, Method method, DateTime now) =>
      Payment(
        'DEMO-${now.microsecondsSinceEpoch}-${++_sequence}',
        billId,
        amount,
        method,
        now,
        now.add(const Duration(minutes: 15)),
      );
  @override
  PaymentStatus check(Payment payment, DateTime now) =>
      !now.isBefore(payment.expires)
      ? PaymentStatus.expired
      : PaymentStatus.pending;
}
