import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../models/entities.dart';
import '../models/user_role.dart';
import 'mock_database_provider.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.demoMode) {
    return MockAuthRepository(ref.watch(mockDatabaseProvider));
  }
  throw StateError('Supabase authentication is not integrated yet.');
});

class SessionNotifier extends Notifier<UserRole?> {
  String? profileId;

  @override
  UserRole? build() => null;

  // A different profile can have the same role.
  @override
  bool updateShouldNotify(UserRole? previous, UserRole? next) => true;

  Future<void> signIn(String email, String password) async {
    final account = await ref
        .read(authRepositoryProvider)
        .signIn(email, password);
    profileId = account.profileId;
    state = account.role;
  }

  void signOut() {
    profileId = null;
    state = null;
  }
}

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;
  void set(ThemeMode mode) => state = mode;
}

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => const Locale('id');
  void set(String code) => state = Locale(code);
}

final sessionProvider = NotifierProvider<SessionNotifier, UserRole?>(
  SessionNotifier.new,
);
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

final currentProfileProvider = Provider<Profile?>((ref) {
  if (ref.watch(sessionProvider) == null) return null;
  final id = ref.read(sessionProvider.notifier).profileId;
  return ref
      .watch(mockDatabaseProvider)
      .profiles
      .where((p) => p.id == id)
      .firstOrNull;
});
