import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/student_summary.dart';
import '../repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (!AppConfig.demoMode) {
    throw FeatureUnavailable('dashboard');
  }
  ref.watch(sessionProvider);
  return MockDashboardRepository(
    ref.watch(mockDatabaseProvider),
    ref.read(sessionProvider.notifier).profileId ?? '',
  );
});

final studentSummaryProvider = FutureProvider<StudentSummary>((ref) {
  final revision = ref.watch(mockDatabaseProvider).learningRevision;
  void refresh() => ref.invalidateSelf();
  revision.addListener(refresh);
  ref.onDispose(() => revision.removeListener(refresh));
  return ref.watch(dashboardRepositoryProvider).studentSummary();
});
