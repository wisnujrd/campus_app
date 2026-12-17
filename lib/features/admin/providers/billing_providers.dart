import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../finance/models/payment.dart';
import '../repositories/supabase_billing_admin_repository.dart';

final billingAdminRepositoryProvider =
    Provider<SupabaseBillingAdminRepository?>((ref) {
      final client = ref.watch(supabaseClientProvider);
      final role = ref.watch(sessionProvider);
      final profile = ref.watch(currentProfileProvider);
      if (client == null || role != UserRole.admin || profile == null) {
        return null;
      }
      return SupabaseBillingAdminRepository(client, profile.id);
    });

final adminBillsProvider = FutureProvider.autoDispose<List<AdminBillRow>>((
  ref,
) {
  final repo = ref.watch(billingAdminRepositoryProvider);
  if (repo == null) throw AdminAccessMissing();
  return repo.bills();
}, retry: (_, _) => null);

final adminBillStudentsProvider = FutureProvider.autoDispose<List<AdminOption>>(
  (ref) {
    final repo = ref.watch(billingAdminRepositoryProvider);
    if (repo == null) throw AdminAccessMissing();
    return repo.students();
  },
  retry: (_, _) => null,
);

final adminBillSemestersProvider =
    FutureProvider.autoDispose<List<AdminOption>>((ref) {
      final repo = ref.watch(billingAdminRepositoryProvider);
      if (repo == null) throw AdminAccessMissing();
      return repo.semesters();
    }, retry: (_, _) => null);

final adminBillPaymentsProvider = FutureProvider.autoDispose
    .family<List<Payment>, String>((ref, billId) {
      final repo = ref.watch(billingAdminRepositoryProvider);
      if (repo == null) throw AdminAccessMissing();
      return repo.payments(billId);
    }, retry: (_, _) => null);

class AdminAccessMissing implements Exception {
  const AdminAccessMissing();
}
