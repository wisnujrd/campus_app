import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/repositories/supabase_auth_repository.dart';
import '../models/entities.dart';
import '../models/user_role.dart';
import 'mock_database_provider.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseAuthRepository(client);
  if (AppConfig.demoMode) {
    return MockAuthRepository(ref.watch(mockDatabaseProvider));
  }
  throw StateError('Supabase authentication is not integrated yet.');
});

class SessionNotifier extends Notifier<UserRole?> {
  String? profileId;
  BackendIdentity? identity;
  bool _signingIn = false;
  int _revision = 0;
  Future<void>? _logout;

  @override
  UserRole? build() {
    final client = ref.watch(supabaseClientProvider);
    if (client != null) {
      final subscription = client.auth.onAuthStateChange.listen((event) {
        if (!_signingIn) unawaited(_restore(client));
      }, onError: (Object _) => _clear());
      ref.onDispose(() {
        _revision++;
        unawaited(subscription.cancel());
      });
      scheduleMicrotask(() => unawaited(_restore(client)));
    }
    return null;
  }

  void _clear() {
    _revision++;
    identity = null;
    profileId = null;
    state = null;
  }

  Future<void> _restore(SupabaseClient client) async {
    if (!ref.mounted || _signingIn || _logout != null) return;
    final session = client.auth.currentSession;
    if (session == null || session.isExpired) {
      _clear();
      return;
    }
    if (profileId != null && profileId != session.user.id) _clear();
    final revision = ++_revision;
    try {
      final resolved = await SupabaseAuthRepository(client).resolve(session);
      if (!ref.mounted ||
          revision != _revision ||
          client.auth.currentUser?.id != resolved.profile.id) {
        return;
      }
      identity = resolved;
      profileId = resolved.profile.id;
      state = resolved.role;
    } catch (_) {
      if (ref.mounted && revision == _revision) _clear();
    }
  }

  // A different profile can have the same role.
  @override
  bool updateShouldNotify(UserRole? previous, UserRole? next) => true;

  Future<void> signIn(String email, String password) async {
    final client = ref.read(supabaseClientProvider);
    if (client != null) {
      _signingIn = true;
      _clear();
      final revision = _revision;
      try {
        await _logout;
        final resolved = await SupabaseAuthRepository(
          client,
        ).signInIdentity(email, password);
        if (!ref.mounted ||
            revision != _revision ||
            client.auth.currentUser?.id != resolved.profile.id) {
          throw const BackendAuthFailure('session');
        }
        identity = resolved;
        profileId = resolved.profile.id;
        state = resolved.role;
      } catch (_) {
        try {
          await client.auth
              .signOut(scope: SignOutScope.local)
              .timeout(SupabaseAuthRepository.timeout);
        } catch (_) {
          // The application session is already cleared.
        }
        rethrow;
      } finally {
        _signingIn = false;
      }
      return;
    }
    final account = await ref
        .read(authRepositoryProvider)
        .signIn(email, password);
    profileId = account.profileId;
    state = account.role;
  }

  void signOut() {
    final client = ref.read(supabaseClientProvider);
    _clear();
    if (client != null) {
      _logout = _signOutBackend(client).whenComplete(() => _logout = null);
      unawaited(_logout);
    }
  }

  Future<void> _signOutBackend(SupabaseClient client) async {
    try {
      await client.auth
          .signOut(scope: SignOutScope.local)
          .timeout(SupabaseAuthRepository.timeout);
    } catch (_) {
      // Keep private routes closed when revocation is unavailable.
    }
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
  if (ref.watch(supabaseClientProvider) != null) {
    return ref.read(sessionProvider.notifier).identity?.profile;
  }
  final id = ref.read(sessionProvider.notifier).profileId;
  return ref
      .watch(mockDatabaseProvider)
      .profiles
      .where((p) => p.id == id)
      .firstOrNull;
});
