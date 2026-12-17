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

enum AuthMode { demo, supabase, unavailable }

final authModeProvider = Provider<AuthMode>((ref) {
  if (AppConfig.demoMode) return AuthMode.demo;
  return ref.watch(supabaseClientProvider) == null
      ? AuthMode.unavailable
      : AuthMode.supabase;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(authModeProvider) == AuthMode.demo) {
    return MockAuthRepository(ref.watch(mockDatabaseProvider));
  }
  final client = ref.watch(supabaseClientProvider);
  return client == null
      ? const UnavailableAuthRepository()
      : SupabaseAuthRepository(client);
});

class SessionNotifier extends Notifier<UserRole?> {
  String? profileId;
  Profile? _profile;
  BackendIdentity? identity;
  int _revision = 0;
  Future<void>? _login, _logout;

  @override
  UserRole? build() {
    final client = ref.watch(supabaseClientProvider);
    final repository = ref.read(authRepositoryProvider);
    final ended = repository.sessionEnded.listen((_) {
      if (ref.mounted && _login == null && _logout == null) _clear();
    }, onError: (Object _) {});
    final events = client?.auth.onAuthStateChange.listen(
      (event) {
        if (!ref.mounted || _login != null || _logout != null) return;
        if (event.event == AuthChangeEvent.tokenRefreshed ||
            event.event == AuthChangeEvent.userUpdated ||
            (event.event == AuthChangeEvent.signedIn &&
                profileId != client.auth.currentUser?.id)) {
          unawaited(restore());
        }
      },
      onError: (Object _) {
        if (ref.mounted && _login == null && _logout == null) _clear();
      },
    );
    ref.onDispose(() {
      _revision++;
      unawaited(ended.cancel());
      unawaited(events?.cancel());
    });
    if (client != null) {
      scheduleMicrotask(() {
        if (ref.mounted) unawaited(restore());
      });
    }
    return null;
  }

  void _clear() {
    _revision++;
    _profile = null;
    identity = null;
    profileId = null;
    state = null;
  }

  void _apply(AuthAccount account) {
    final profile = account.profile;
    _profile = profile;
    identity = profile == null
        ? null
        : (
            profile: profile,
            role: account.role,
            identifier: profile is BackendProfile ? profile.identifier : null,
            program: profile is BackendProfile ? profile.program : null,
            cohort: profile is BackendProfile ? profile.cohort : null,
          );
    profileId = account.profileId;
    state = account.role;
  }

  bool _current(int revision, AuthAccount account) {
    if (!ref.mounted || revision != _revision) return false;
    final client = ref.read(supabaseClientProvider);
    return client == null || client.auth.currentUser?.id == account.profileId;
  }

  Future<void> restore() async {
    if (_login != null || _logout != null) return;
    final client = ref.read(supabaseClientProvider);
    if (client != null &&
        profileId != null &&
        profileId != client.auth.currentUser?.id) {
      _clear();
    }
    final revision = ++_revision;
    try {
      final account = await ref.read(authRepositoryProvider).restoreSession();
      if (account != null && _current(revision, account)) {
        _apply(account);
      } else if (account == null && ref.mounted && revision == _revision) {
        _clear();
      }
    } catch (_) {
      if (ref.mounted && revision == _revision) _clear();
    }
  }

  @override
  bool updateShouldNotify(UserRole? previous, UserRole? next) => true;

  Future<void> signIn(String email, String password) {
    if (_login != null) {
      return Future.error(const AuthFailure(AuthFailureReason.unexpected));
    }
    final repo = ref.read(authRepositoryProvider);
    _clear();
    final revision = _revision;
    final logout = _logout;
    return _login =
        Future<void>.microtask(() async {
          await logout;
          if (!ref.mounted || revision != _revision) return;
          final account = await repo.signIn(email, password);
          if (_current(revision, account)) _apply(account);
        }).whenComplete(() {
          _login = null;
        });
  }

  Future<void> signOut() {
    final repo = ref.read(authRepositoryProvider);
    final pending = _login;
    _clear();
    return _logout ??=
        Future<void>.microtask(() async {
          try {
            await pending;
          } catch (_) {}
          await repo.signOut();
        }).whenComplete(() {
          _logout = null;
        });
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
  final notifier = ref.read(sessionProvider.notifier);
  if (notifier._profile != null ||
      ref.watch(authModeProvider) == AuthMode.supabase) {
    return notifier._profile;
  }
  final id = ref.read(sessionProvider.notifier).profileId;
  return ref
      .watch(mockDatabaseProvider)
      .profiles
      .where((p) => p.id == id)
      .firstOrNull;
});
