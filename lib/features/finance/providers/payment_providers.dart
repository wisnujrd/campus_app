import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/payment.dart';
import '../repositories/payment_repository.dart';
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
  if (!ref.watch(paymentDemoProvider)) throw FeatureUnavailable('payment');
  if (profile == null || ref.watch(sessionProvider) != UserRole.student) {
    throw PaymentIssue.forbidden;
  }
  return MockPaymentRepository(
    ref.watch(mockDatabaseProvider),
    profile.id,
    ref.watch(paymentGatewayProvider),
    ref.watch(paymentClockProvider),
  );
});
final paymentSummaryProvider = Provider.autoDispose(
  (ref) => ref.watch(paymentRepositoryProvider).bills(),
);
