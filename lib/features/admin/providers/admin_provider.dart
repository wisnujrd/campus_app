import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../notifications/providers/campus_services.dart';
import '../repositories/admin_repository.dart';

final adminRepositoryProvider = Provider<MockAdminRepository?>((ref) {
  if (!ref.watch(campusServicesDemo) ||
      ref.watch(sessionProvider) != UserRole.admin) {
    return null;
  }
  final profile = ref.watch(currentProfileProvider);
  if (profile == null) return null;
  return MockAdminRepository(
    ref.watch(mockDatabaseProvider),
    profile.id,
    ref.watch(campusServicesClock),
  );
});
