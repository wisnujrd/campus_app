import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../repositories/supabase_announcement_admin_repository.dart';

final announcementAdminRepositoryProvider =
    Provider<SupabaseAnnouncementAdminRepository?>((ref) {
      final client = ref.watch(supabaseClientProvider);
      final role = ref.watch(sessionProvider);
      if (client == null || role != UserRole.admin) return null;
      return SupabaseAnnouncementAdminRepository(client);
    });

final adminAnnouncementsProvider =
    FutureProvider.autoDispose<List<AdminNoticeRow>>((ref) {
      final repo = ref.watch(announcementAdminRepositoryProvider);
      if (repo == null) return Future.value(const []);
      return repo.list();
    }, retry: (_, _) => null);
