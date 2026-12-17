import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/payment.dart';
import '../repositories/payment_repository.dart';
import '../repositories/supabase_payment_repository.dart';
import '../services/payment_gateway.dart';

final paymentDemoProvider = Provider<bool>((ref) => AppConfig.demoMode);
final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => MockPaymentGateway(),
);
final paymentClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final profile = ref.watch(currentProfileProvider);
  final student =
      profile != null && ref.watch(sessionProvider) == UserRole.student;
  if (ref.watch(paymentDemoProvider)) {
    if (!student) throw PaymentIssue.forbidden;
    return MockPaymentRepository(
      ref.watch(mockDatabaseProvider),
      profile.id,
      ref.watch(paymentGatewayProvider),
      ref.watch(paymentClockProvider),
    );
  }
  if (ref.watch(authModeProvider) != AuthMode.supabase) {
    throw FeatureUnavailable('payment');
  }
  if (!student) throw PaymentIssue.forbidden;
  return SupabasePaymentRepository(
    Supabase.instance.client,
    profile.id,
    ref.watch(paymentClockProvider),
  );
}, retry: (_, _) => null);

/// The active student's bills. Pages reload it after a change; not retried
/// automatically, the page offers a retry.
final paymentSummaryProvider = FutureProvider.autoDispose<List<Bill>>(
  (ref) => ref.watch(paymentRepositoryProvider).bills(),
  retry: (_, _) => null,
);

/// The active student's transactions, newest first.
final paymentHistoryProvider = FutureProvider.autoDispose<List<Payment>>(
  (ref) => ref.watch(paymentRepositoryProvider).history(),
  retry: (_, _) => null,
);

/// Whether the gateway sandbox takes simulated outcomes, as the server said
/// last. The page shows the sandbox controls only then.
final paymentSandboxProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(paymentRepositoryProvider).sandbox(),
  retry: (_, _) => null,
);
