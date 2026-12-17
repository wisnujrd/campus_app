import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../academic/providers/academic_providers.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/lecturer_models.dart';
import '../repositories/lecturer_repository.dart';
import '../repositories/supabase_lecturer_repository.dart';

final lecturerRepositoryProvider = Provider<LecturerRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) {
    ref.watch(sessionProvider);
    return SupabaseLecturerRepository(
      client,
      ref.read(sessionProvider.notifier).identity,
    );
  }
  if (!AppConfig.demoMode) {
    throw FeatureUnavailable('lecturer');
  }
  ref.watch(sessionProvider);
  return MockLecturerRepository(
    ref.watch(mockDatabaseProvider),
    ref.read(sessionProvider.notifier).profileId ?? '',
  );
});

class LecturerNotifier extends AsyncNotifier<LecturerData> {
  @override
  Future<LecturerData> build() => ref.watch(lecturerRepositoryProvider).load();

  /// Runs a change and returns the rule it broke, or null on success.
  Future<GradeIssue?> run(
    Future<void> Function(LecturerRepository repo) action,
  ) async {
    final repo = ref.read(lecturerRepositoryProvider);
    try {
      await action(repo);
    } on GradeFailure catch (e) {
      return e.issue;
    }
    state = AsyncData(await repo.load());
    ref.invalidate(academicProvider);
    ref.invalidate(studentSummaryProvider);
    return null;
  }
}

final lecturerProvider = AsyncNotifierProvider<LecturerNotifier, LecturerData>(
  LecturerNotifier.new,
);
