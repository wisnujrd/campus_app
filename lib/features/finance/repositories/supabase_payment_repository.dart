import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/entities.dart';
import '../models/payment.dart';
import 'payment_repository.dart';

/// Tuition bills and transactions from public.bills and public.payments.
///
/// Reads use RLS. Starting, checking and cancelling go through server RPCs;
/// final settlement still belongs to apply_verified_payment so only the
/// gateway (or an administrator in the local simulation) can mark a bill paid.
/// The filters on the student repeat what RLS already enforces.
class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(this._client, this.profile, this.clock);
  final SupabaseClient _client;
  final String profile;
  final DateTime Function() clock;

  /// The history shows the newest transactions only.
  static const limit = 100;
  static const _timeout = Duration(seconds: 20);
  static const _bills =
      'id,student_id,semester_id,amount_rp,due_on,paid_at,semesters(code)';
  static const _payments =
      'id,bill_id,amount_rp,method,status,created_at,expires_at,finished_at,'
      'bills!inner(student_id)';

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

  Future<Payment> _payment(String id) async {
    final row = await _client
        .from('payments')
        .select(_payments)
        .eq('id', id)
        .eq('bills.student_id', profile)
        .maybeSingle()
        .timeout(_timeout);
    final payment = row == null ? null : paymentFromRow(row, clock());
    if (payment == null) throw PaymentIssue.forbidden;
    return payment;
  }

  @override
  Future<Payment> start(String billId, Method method) => _guard(() async {
    final id = await _client
        .rpc<String>(
          'start_my_payment',
          params: {'target_bill': billId, 'payment_method': method.name},
        )
        .timeout(_timeout);
    return _payment(id);
  });

  @override
  Future<Payment> check(String id) => _guard(() async {
    await _client
        .rpc<String>('check_my_payment', params: {'target_payment': id})
        .timeout(_timeout);
    return _payment(id);
  });

  @override
  Future<Payment> cancel(String id) => _guard(() async {
    await _client
        .rpc<String>('cancel_my_payment', params: {'target_payment': id})
        .timeout(_timeout);
    return _payment(id);
  });

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (error) {
      if (paymentIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }
}

/// The issue behind a refusal from the tuition RPCs.
PaymentIssue? paymentIssueOf(PostgrestException error) {
  final message = error.message.toLowerCase();
  if (message.contains('bill_paid') ||
      message.contains('payment_already_final')) {
    return PaymentIssue.paid;
  }
  return switch (error.code) {
    '42501' => PaymentIssue.forbidden,
    '22023' || '23514' => PaymentIssue.invalidTransition,
    _ => null,
  };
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
/// or statuses are skipped.
Payment? paymentFromRow(Map<String, dynamic> row, DateTime now) {
  final method = Method.values.asNameMap()[row['method']];
  var status = PaymentStatus.values.asNameMap()[row['status']];
  final amount = row['amount_rp'];
  final created = DateTime.tryParse('${row['created_at']}');
  final expires = DateTime.tryParse('${row['expires_at']}');
  if (method == null ||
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
  return Payment(
    row['id'] as String,
    row['bill_id'] as String,
    amount.toInt(),
    method,
    created.toLocal(),
    expires.toLocal(),
    status: status,
    finished: finished,
  );
}
