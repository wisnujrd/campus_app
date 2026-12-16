import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../core/config/app_config.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/repositories/supabase_auth_repository.dart';
import '../models/entities.dart';
import '../models/user_role.dart';
import 'mock_database_provider.dart';

enum AuthMode { demo, supabase, unavailable }

/// Demo mode wins over a Supabase config. Release builds never run the demo.
final authModeProvider = Provider<AuthMode>((ref) {
  if (AppConfig.demoMode) return AuthMode.demo;
  if (AppConfig.hasSupabase) return AuthMode.supabase;
  return AuthMode.unavailable;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => switch (ref.watch(authModeProvider)) {
    AuthMode.demo => MockAuthRepository(ref.watch(mockDatabaseProvider)),
    AuthMode.supabase => SupabaseAuthRepository(Supabase.instance.client),
    AuthMode.unavailable => const UnavailableAuthRepository(),
  },
);

class SessionNotifier extends Notifier<UserRole?> {
  String? profileId;

  /// Backend profile snapshot. Null in the demo, which reads the mock store.
  Profile? profile;

  @override
  UserRole? build() {
    final ended = ref
        .read(authRepositoryProvider)
        .sessionEnded
        .listen((_) => _clear(), onError: (Object _) {});
    ref.onDispose(ended.cancel);
    return null;
  }

  // A different profile can have the same role.
  @override
  bool updateShouldNotify(UserRole? previous, UserRole? next) => true;

  Future<void> signIn(String email, String password) async {
    _apply(await ref.read(authRepositoryProvider).signIn(email, password));
  }

  /// Restores a stored session at launch. Never throws: a failed restore
  /// leaves the user on the login page.
  Future<void> restore() async {
    try {
      final account = await ref.read(authRepositoryProvider).restoreSession();
      if (account != null) _apply(account);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'session',
          context: ErrorDescription('while restoring the stored session'),
        ),
      );
    }
  }

  /// Clears the app session first, then ends the backend session.
  Future<void> signOut() async {
    final repository = ref.read(authRepositoryProvider);
    _clear();
    await repository.signOut();
  }

  void _apply(AuthAccount account) {
    profileId = account.profileId;
    profile = account.profile;
    state = account.role;
  }

  void _clear() {
    if (profileId == null && profile == null && state == null) return;
    profileId = null;
    profile = null;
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
  final session = ref.read(sessionProvider.notifier);
  if (session.profile case final profile?) return profile;
  final id = session.profileId;
  return ref
      .watch(mockDatabaseProvider)
      .profiles
      .where((p) => p.id == id)
      .firstOrNull;
});
