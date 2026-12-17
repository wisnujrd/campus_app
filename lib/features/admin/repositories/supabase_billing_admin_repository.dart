import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/entities.dart';
import '../../finance/models/payment.dart';
import '../../finance/repositories/supabase_payment_repository.dart';
import '../models/admin_models.dart';

typedef AdminBillRow = ({Bill bill, String studentName, String semesterCode});
typedef AdminOption = ({String id, String label});

/// Bills and transactions for the administrator. Reads use RLS; writes use
/// the validated admin_save_bill and admin_settle_payment RPCs.
class SupabaseBillingAdminRepository {
  SupabaseBillingAdminRepository(this._client, this.profile);
  final SupabaseClient _client;
  final String profile;

  static const _timeout = Duration(seconds: 20);
  static const _billFields =
      'id,student_id,semester_id,amount_rp,due_on,paid_at,'
      'students(profiles!students_id_fkey(full_name)),semesters(code)';
  static const _paymentFields =
      'id,bill_id,amount_rp,method,status,created_at,expires_at,finished_at';

  Future<List<AdminBillRow>> bills() async {
    final rows = await _client
        .from('bills')
        .select(_billFields)
        .order('due_on', ascending: false)
        .limit(500)
        .timeout(_timeout);
    final result = <AdminBillRow>[];
    for (final row in rows) {
      final bill = billFromRow(row);
      if (bill == null) continue;
      final student = row['students'];
      final profile = student is Map ? student['profiles'] : null;
      final semester = row['semesters'];
      result.add((
        bill: bill,
        studentName: profile is Map && profile['full_name'] is String
            ? profile['full_name'] as String
            : bill.studentId,
        semesterCode: semester is Map && semester['code'] is String
            ? semester['code'] as String
            : bill.semesterId,
      ));
    }
    return result;
  }

  Future<List<AdminOption>> students() async {
    final rows = await _client
        .from('students')
        .select('id,nim,profiles!students_id_fkey(full_name)')
        .order('nim')
        .limit(500)
        .timeout(_timeout);
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          label:
              '${row['profiles']?['full_name'] ?? row['id']} · ${row['nim']}',
        ),
    ];
  }

  Future<List<AdminOption>> semesters() async {
    final rows = await _client
        .from('semesters')
        .select('id,code')
        .order('starts_on', ascending: false)
        .limit(100)
        .timeout(_timeout);
    return [
      for (final row in rows)
        (id: row['id'] as String, label: row['code'] as String),
    ];
  }

  Future<List<Payment>> payments(String billId) async {
    final rows = await _client
        .from('payments')
        .select(_paymentFields)
        .eq('bill_id', billId)
        .order('created_at', ascending: false)
        .limit(100)
        .timeout(_timeout);
    final now = DateTime.now();
    return [
      for (final row in rows)
        if (paymentFromRow(row, now) case final payment?) payment,
    ];
  }

  Future<void> saveBill({
    String? id,
    required String student,
    required String semester,
    required int amount,
    required DateTime due,
  }) async {
    try {
      await _client
          .rpc<String>(
            'admin_save_bill',
            params: {
              'target_id': id,
              'target_student': student,
              'target_semester': semester,
              'amount_rp': amount,
              'due_on': due.toIso8601String().split('T').first,
            },
          )
          .timeout(_timeout);
    } on PostgrestException catch (error) {
      if (adminIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }

  Future<void> settle(String paymentId, PaymentStatus outcome) async {
    try {
      await _client
          .rpc<String>(
            'admin_settle_payment',
            params: {'target_payment': paymentId, 'outcome': outcome.name},
          )
          .timeout(_timeout);
    } on PostgrestException catch (error) {
      if (adminIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }
}

AdminIssue? adminIssueOf(PostgrestException error) => switch (error.code) {
  '42501' => AdminIssue.access,
  '23505' => AdminIssue.duplicate,
  '23514' => AdminIssue.inUse,
  '22023' || '23503' || '23502' => AdminIssue.invalid,
  _ => null,
};
