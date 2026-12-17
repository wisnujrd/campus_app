import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/learning.dart';
import '../pages/learning_editor.dart';
import '../repositories/learning_repository.dart';
import '../repositories/supabase_learning_repository.dart';
import '../services/learning_storage.dart';
import '../services/supabase_learning_storage.dart';

/// File checks for the demo store and for letters.
final learningStorageProvider = Provider<LearningStorage>(
  (ref) => MockLearningStorage(),
);
final learningClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final learningDemoProvider = Provider<bool>((ref) => AppConfig.demoMode);

/// Lets the user pick a file for an item or a submission.
final learningPickerProvider =
    Provider<Future<LearningAttachment?> Function(LearningStorage)>(
      (ref) => pickLearningFile,
    );

/// Opens a download or external link outside the app.
final learningLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (link) => launchUrl(link, mode: LaunchMode.externalApplication),
);

/// E-learning of the signed-in student or lecturer: the demo store in demo
/// mode, the server in backend mode. Other roles are refused, and a backend
/// that is not configured makes the feature unavailable. Not retried: the
/// result only changes with the session or the mode.
final learningRepositoryProvider = Provider<LearningRepository>((ref) {
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  final member = role == UserRole.student || role == UserRole.lecturer;
  if (ref.watch(learningDemoProvider)) {
    if (profile == null || !member) throw LearningIssue.forbidden;
    final db = ref.watch(mockDatabaseProvider);
    return MockLearningRepository(
      db,
      profile.id,
      role!,
      ref.watch(learningClockProvider),
      ref.watch(learningStorageProvider),
      changed: () => db.learningRevision.value++,
    );
  }
  if (ref.watch(authModeProvider) != AuthMode.supabase) {
    throw FeatureUnavailable('elearning');
  }
  if (profile == null || !member) throw LearningIssue.forbidden;
  final client = Supabase.instance.client;
  return SupabaseLearningRepository(
    client,
    profile.id,
    role!,
    ref.watch(learningClockProvider),
    SupabaseLearningStorage(client),
  );
}, retry: (_, _) => null);

/// Classes, items, progress and submissions. Pages reload it after each
/// action; the demo store also reloads it when another page changes it. Not
/// retried automatically: pages offer a retry.
final learningBoardProvider = FutureProvider.autoDispose<LearningBoard>((ref) {
  final repo = ref.watch(learningRepositoryProvider);
  if (repo is MockLearningRepository) {
    final revision = repo.db.learningRevision;
    void refresh() => ref.invalidateSelf();
    revision.addListener(refresh);
    ref.onDispose(() => revision.removeListener(refresh));
  }
  return repo.board();
}, retry: (_, _) => null);

/// The students of an assignment's class with their submissions, for the
/// class lecturer.
final learningRosterProvider = FutureProvider.autoDispose
    .family<List<SubmissionRow>, LearningItem>(
      (ref, item) => ref.watch(learningRepositoryProvider).roster(item),
      retry: (_, _) => null,
    );
