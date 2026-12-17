import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/entities.dart';
import '../models/payment.dart';
import 'payment_repository.dart';

/// Tuition bills and transactions on the server.
///
/// Bills and history are read from public.bills and public.payments through
/// RLS. The filters on the student repeat what RLS already enforces, so the
/// queries stay explicit. Transactions go through the payments Edge Function
/// (supabase/functions/payments), which holds the service role: the client
/// never writes either table, and only the gateway, here its sandbox, may say
/// that a bill was paid.
class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(
    this._client,
    this.profile,
    this.clock, {
    String Function()? newKey,
  }) : _newKey = newKey ?? checkoutKey;
  final SupabaseClient _client;
  final String profile;
  final DateTime Function() clock;
  final String Function() _newKey;

  /// The sandbox flag of the server's latest reply, unknown before one.
  bool? _sandbox;

  /// The history shows the newest transactions only.
  static const limit = 100;
  static const function = 'payments';
  static const _timeout = Duration(seconds: 20);
  static const _bills =
      'id,student_id,semester_id,amount_rp,due_on,paid_at,semesters(code)';
  static const _payments =
      'id,bill_id,amount_rp,method,status,gateway_reference,created_at,'
      'expires_at,finished_at,bills!inner(student_id)';

  @override
  bool get transactions => true;

  @override
  Future<List<Bill>> bills() async {
    final rows = await _client
        .from('bills')
        .select(_bills)
        .eq('student_id', profile)
        .order('due_on')
        .limit(limit)
        .timeout(_timeout);
    return [
      for (final row in rows)
        if (billFromRow(row) case final bill?) bill,
    ];
  }

  @override
  Future<List<Payment>> history() async {
    final rows = await _client
        .from('payments')
        .select(_payments)
        .eq('bills.student_id', profile)
        .order('created_at', ascending: false)
        .limit(limit)
        .timeout(_timeout);
    final now = clock();
    return [
      for (final row in rows)
        if (paymentFromRow(row, now) case final payment?) payment,
    ];
  }

  /// The server takes the amount from the bill; the request names none. One
  /// key per checkout makes a repeated request safe, so a request whose reply
  /// was lost is sent once more with the same key and returns the same
  /// transaction instead of a second one.
  @override
  Future<Payment> start(String billId, Method method) => _payment({
    'action': 'start',
    'bill_id': billId,
    'method': method.name,
    'checkout_key': _newKey(),
  }, attempts: 2);

  /// Also has the server record a pending transaction past its deadline as
  /// expired.
  @override
  Future<Payment> check(String id) =>
      _payment({'action': 'check', 'payment_id': id});

  @override
  Future<Payment> cancel(String id) =>
      _payment({'action': 'cancel', 'payment_id': id});

  @override
  Future<bool> sandbox() async {
    if (_sandbox case final known?) return known;
    try {
      await _invoke(const {'action': 'info'});
    } on PaymentIssue {
      // Unknown: the sandbox controls stay hidden.
    }
    return _sandbox ?? false;
  }

  @override
  Future<Payment> settle(String id, PaymentStatus outcome) async {
    if (outcome != PaymentStatus.success && outcome != PaymentStatus.failed) {
      throw PaymentIssue.invalidTransition;
    }
    return _payment({
      'action': 'simulate',
      'payment_id': id,
      'outcome': outcome.name,
    });
  }

  Future<Payment> _payment(Map<String, Object> body, {int attempts = 1}) async {
    final row = (await _invoke(body, attempts: attempts))['payment'];
    final payment = row is Map
        ? paymentFromRow(Map<String, dynamic>.from(row), clock())
        : null;
    // A reply without a transaction the app knows is a compatibility error.
    return payment ?? (throw PaymentIssue.unavailable);
  }

  /// Calls the function. Every failure becomes a [PaymentIssue] without the
  /// server's text. Only a request that got no reply is sent again.
  Future<Map<String, dynamic>> _invoke(
    Map<String, Object> body, {
    int attempts = 1,
  }) async {
    for (var attempt = 1; ; attempt++) {
      try {
        final response = await _client.functions
            .invoke(function, body: body)
            .timeout(_timeout);
        final data = response.data;
        if (data is! Map) throw PaymentIssue.unavailable;
        final reply = Map<String, dynamic>.from(data);
        _sandbox = reply['sandbox'] == true;
        return reply;
      } on FunctionException catch (e) {
        if (e is FunctionsFetchException && attempt < attempts) continue;
        if (e.details case {'sandbox': final bool sandbox}) _sandbox = sandbox;
        throw paymentIssueFor(e.status, e.details);
      } on TimeoutException {
        if (attempt < attempts) continue;
        throw PaymentIssue.unavailable;
      } on PaymentIssue {
        rethrow;
      } catch (_) {
        throw PaymentIssue.unavailable;
      }
    }
  }
}

/// The refusal behind a failed call to the payments function. Only the HTTP
/// status and the function's own error code are read, never its text.
PaymentIssue paymentIssueFor(int status, Object? details) {
  final code = details is Map ? details['error'] : null;
  return switch (status) {
    // No valid session, or a bill or transaction that is not the caller's.
    401 || 404 => PaymentIssue.forbidden,
    403 when code == 'sandbox_disabled' => PaymentIssue.sandboxOff,
    403 => PaymentIssue.forbidden,
    409 when code == 'bill_paid' => PaymentIssue.paid,
    409 when code == 'payment_expired' => PaymentIssue.expired,
    409 => PaymentIssue.invalidTransition,
    _ => PaymentIssue.unavailable,
  };
}

/// A random version 4 UUID, the checkout_key of one checkout.
String checkoutKey([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) source.nextInt(256)];
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = [
    for (final b in bytes) b.toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// A bill row as the app shows it. The semester is kept as its code, the
/// same key the demo store uses, so the page labels both alike.
Bill? billFromRow(Map<String, dynamic> row) {
  final amount = row['amount_rp'];
  final due = DateTime.tryParse('${row['due_on']}');
  if (amount is! num || due == null) return null;
  final semester = row['semesters'];
  return Bill(
    row['id'] as String,
    row['student_id'] as String,
    semester is Map && semester['code'] is String
        ? semester['code'] as String
        : row['semester_id'] as String,
    amount.toInt(),
    due,
    row['paid_at'] == null ? 'unpaid' : 'paid',
  );
}

/// A transaction row as the app shows it, with local times. A pending
/// transaction past its deadline reads as expired: the gateway can no longer
/// complete it, even before the server records the outcome. Unknown methods
/// or statuses are skipped. Rows from the payments function have the same
/// shape.
Payment? paymentFromRow(Map<String, dynamic> row, DateTime now) {
  final id = row['id'], bill = row['bill_id'];
  final method = Method.values.asNameMap()[row['method']];
  var status = PaymentStatus.values.asNameMap()[row['status']];
  final amount = row['amount_rp'];
  final created = DateTime.tryParse('${row['created_at']}');
  final expires = DateTime.tryParse('${row['expires_at']}');
  if (id is! String ||
      bill is! String ||
      method == null ||
      status == null ||
      amount is! num ||
      created == null ||
      expires == null) {
    return null;
  }
  if (status == PaymentStatus.pending && !now.isBefore(expires)) {
    status = PaymentStatus.expired;
  }
  final finished = row['finished_at'] == null
      ? null
      : DateTime.tryParse('${row['finished_at']}')?.toLocal();
  final reference = row['gateway_reference'];
  return Payment(
    id,
    bill,
    amount.toInt(),
    method,
    created.toLocal(),
    expires.toLocal(),
    status: status,
    finished: finished,
    reference: reference is String && reference.isNotEmpty ? reference : null,
  );
}
