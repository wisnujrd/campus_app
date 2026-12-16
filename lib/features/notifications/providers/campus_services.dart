import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../../../core/config/app_config.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../administration/models/letter.dart';
import '../../administration/repositories/letter_repository.dart';
import '../../administration/repositories/supabase_letter_repository.dart';
import '../../administration/services/letter_document.dart';
import '../../elearning/providers/learning_providers.dart';
import '../models/campus_notice.dart';
import '../repositories/notification_repository.dart';
import '../repositories/supabase_notification_repository.dart';

final campusServicesDemo = Provider<bool>((ref) => AppConfig.demoMode);
final campusServicesClock = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final letterRepositoryProvider = Provider<LetterRepository?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  if (profile == null || role == null) return null;
  if (ref.watch(campusServicesDemo)) {
    return MockLetterRepository(
      ref.watch(mockDatabaseProvider),
      profile.id,
      ref.watch(campusServicesClock),
      ref.watch(learningStorageProvider),
      DemoLetterDocument(),
    );
  }
  if (ref.watch(authModeProvider) != AuthMode.supabase) return null;
  return SupabaseLetterRepository(Supabase.instance.client, profile.id, role);
});

/// The visible letter requests, newest first. Pages reload it after a change;
/// not retried automatically, the page offers a retry.
final letterListProvider = FutureProvider.autoDispose<List<LetterRequest>>((
  ref,
) {
  final repo = ref.watch(letterRepositoryProvider);
  if (repo == null) return const [];
  return repo.list();
}, retry: (_, _) => null);
final notificationRepositoryProvider = Provider<NotificationRepository?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  final role = ref.watch(sessionProvider);
  if (profile == null || role == null) return null;
  if (ref.watch(campusServicesDemo)) {
    return MockNotificationRepository(
      ref.watch(mockDatabaseProvider),
      profile.id,
    );
  }
  if (ref.watch(authModeProvider) != AuthMode.supabase) return null;
  return SupabaseNotificationRepository(
    Supabase.instance.client,
    profile.id,
    role,
  );
});

/// Demo notices are written by other repositories, so reload on each change.
void _followDemoStore(Ref ref, NotificationRepository repo) {
  if (repo is! MockNotificationRepository) return;
  final revision = repo.db.noticeRevision;
  void refresh() {
    // An expired payment can be discovered while rendering its history.
    Future.microtask(() {
      if (ref.mounted) ref.invalidateSelf();
    });
  }

  revision.addListener(refresh);
  ref.onDispose(() => revision.removeListener(refresh));
}

/// The user's notices. Not retried automatically: the page offers a retry
/// and a failed retry would otherwise repeat in the background.
final noticeListProvider = FutureProvider.autoDispose<List<CampusNotice>>((
  ref,
) {
  final repo = ref.watch(notificationRepositoryProvider);
  if (repo == null) return const [];
  _followDemoStore(ref, repo);
  return repo.list();
}, retry: (_, _) => null);
final unreadCountProvider = FutureProvider.autoDispose<int>((ref) {
  final repo = ref.watch(notificationRepositoryProvider);
  if (repo == null) return 0;
  _followDemoStore(ref, repo);
  return repo.unread();
}, retry: (_, _) => null);

/// Unread count for badges, 0 while loading or after a failed load.
final unreadNoticesProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(unreadCountProvider).value ?? 0,
);
