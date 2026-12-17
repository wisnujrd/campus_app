import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../../shared/widgets/app_states.dart';
import '../models/academic_models.dart';
import '../repositories/academic_repository.dart';
import '../repositories/supabase_academic_repository.dart';

final academicRepositoryProvider = Provider<AcademicRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) {
    return SupabaseAcademicRepository(
      client,
      ref.watch(currentProfileProvider)?.id ?? '',
    );
  }
  if (!AppConfig.demoMode) {
    throw FeatureUnavailable('academic');
  }
  return MockAcademicRepository(
    ref.watch(mockDatabaseProvider),
    ref.watch(currentProfileProvider)?.id ?? '',
  );
});

class AcademicNotifier extends AsyncNotifier<AcademicData> {
  AcademicRepository get _repo => ref.read(academicRepositoryProvider);

  @override
  Future<AcademicData> build() => ref.watch(academicRepositoryProvider).load();

  Future<void> setPlanned(String classId, bool planned) async {
    await _repo.setPlanned(classId, planned);
    state = AsyncData(await _repo.load());
  }

  Future<void> submit() async {
    await _repo.submitPlan();
    state = AsyncData(await _repo.load());
  }
}

final academicProvider = AsyncNotifierProvider<AcademicNotifier, AcademicData>(
  AcademicNotifier.new,
);

/// Shared loading and error handling for academic pages.
class AcademicView extends ConsumerWidget {
  const AcademicView(this.builder, {super.key});
  final Widget Function(AcademicData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(academicProvider)
      .when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorStateView(
          error: e,
          onRetry: () => ref.invalidate(academicProvider),
        ),
      );
}
