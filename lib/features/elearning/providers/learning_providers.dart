import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../repositories/elearning_repository.dart';
import '../repositories/learning_repository.dart';
import '../repositories/supabase_elearning_repository.dart';
import '../services/learning_storage.dart';

final learningStorageProvider = Provider<LearningStorage>(
  (ref) => MockLearningStorage(),
);
final learningClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final learningDemoProvider = Provider<bool>((ref) => AppConfig.demoMode);
final learningRepositoryProvider = Provider<LearningRepository?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  if (!ref.watch(learningDemoProvider) ||
      profile == null ||
      (role != UserRole.student && role != UserRole.lecturer)) {
    return null;
  }
  final db = ref.watch(mockDatabaseProvider);
  return MockLearningRepository(
    db,
    profile.id,
    role!,
    ref.watch(learningClockProvider),
    ref.watch(learningStorageProvider),
    changed: () => db.learningRevision.value++,
  );
});

final elearningRepositoryProvider = Provider<ElearningRepository?>((ref) {
  final legacy = ref.watch(learningRepositoryProvider);
  if (legacy != null) {
    return MockElearningRepository(legacy, ref.watch(learningStorageProvider));
  }
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  if (profile == null ||
      (role != UserRole.student && role != UserRole.lecturer)) {
    return null;
  }
  if (AppConfig.demoMode) return null;
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return SupabaseElearningRepository(client, profile.id, role!);
});
