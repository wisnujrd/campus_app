import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../administration/repositories/letter_repository.dart';
import '../../administration/services/letter_document.dart';
import '../../elearning/providers/learning_providers.dart';
import '../repositories/notification_repository.dart';

final campusServicesDemo = Provider<bool>((ref) => AppConfig.demoMode);
final campusServicesClock = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final letterRepositoryProvider = Provider<LetterRepository?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  if (profile == null || !ref.watch(campusServicesDemo)) return null;
  return MockLetterRepository(
    ref.watch(mockDatabaseProvider),
    profile.id,
    ref.watch(campusServicesClock),
    ref.watch(learningStorageProvider),
    DemoLetterDocument(),
  );
});
final notificationRepositoryProvider = Provider<NotificationRepository?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  if (profile == null || !ref.watch(campusServicesDemo)) return null;
  return MockNotificationRepository(
    ref.watch(mockDatabaseProvider),
    profile.id,
  );
});
final unreadNoticesProvider = Provider.autoDispose<int>((ref) {
  final repo = ref.watch(notificationRepositoryProvider);
  final revision = ref.watch(mockDatabaseProvider).noticeRevision;
  void refresh() {
    // An expired payment can be discovered while rendering its history.
    Future.microtask(() {
      if (ref.mounted) ref.invalidateSelf();
    });
  }
  revision.addListener(refresh);
  ref.onDispose(() => revision.removeListener(refresh));
  return repo?.unread ?? 0;
});
