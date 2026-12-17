import 'dart:async';

import 'package:campus_app/features/auth/pages/login_page.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const AuthAccount _admin = (
  profileId: 'uuid-admin',
  role: UserRole.admin,
  profile: Profile('uuid-admin', 'Admin Backend', 'admin@kampusone.test'),
);

class _FakeAuth implements AuthRepository {
  final ended = StreamController<void>.broadcast();
  AuthAccount? stored;
  Future<AuthAccount?>? restoring;
  Future<AuthAccount>? signingIn;
  Object? error;
  var signOuts = 0;

  @override
  Future<AuthAccount> signIn(String email, String password) async {
    if (error case final e?) throw e;
    return signingIn == null ? _admin : await signingIn!;
  }

  @override
  Future<AuthAccount?> restoreSession() async {
    if (error case final e?) throw e;
    return restoring == null ? stored : await restoring!;
  }

  @override
  Future<void> signOut() async => signOuts++;

  @override
  Stream<void> get sessionEnded => ended.stream;
}

ProviderContainer _container(_FakeAuth auth) {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('session with a backend account', () {
    test('uses the backend profile snapshot', () async {
      final container = _container(_FakeAuth());
      await container.read(sessionProvider.notifier).signIn('a', 'b');
      expect(container.read(sessionProvider), UserRole.admin);
      expect(container.read(currentProfileProvider)?.fullName, 'Admin Backend');
    });

    test('restore applies a stored session', () async {
      final container = _container(_FakeAuth()..stored = _admin);
      await container.read(sessionProvider.notifier).restore();
      expect(container.read(sessionProvider), UserRole.admin);
    });

    test('logout invalidates a delayed restore', () async {
      final pending = Completer<AuthAccount?>();
      final container = _container(_FakeAuth()..restoring = pending.future);
      final session = container.read(sessionProvider.notifier);
      final restoring = session.restore();
      await session.signOut();
      pending.complete(_admin);
      await restoring;
      expect(container.read(sessionProvider), isNull);
    });

    test(
      'concurrent login is rejected and logout wins over pending login',
      () async {
        final pending = Completer<AuthAccount>();
        final auth = _FakeAuth()..signingIn = pending.future;
        final container = _container(auth);
        final session = container.read(sessionProvider.notifier);
        final signing = session.signIn('a', 'b');
        await Future<void>.delayed(Duration.zero);
        await expectLater(
          session.signIn('c', 'd'),
          throwsA(isA<AuthFailure>()),
        );
        final ending = session.signOut();
        pending.complete(_admin);
        await signing;
        await ending;
        expect(container.read(sessionProvider), isNull);
        expect(auth.signOuts, 1);
      },
    );

    test(
      'a failing restore leaves the user signed out without logging backend details',
      () async {
        final reported = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = previous);
        final container = _container(_FakeAuth()..error = StateError('boom'));
        await container.read(sessionProvider.notifier).restore();
        expect(container.read(sessionProvider), isNull);
        expect(reported, isEmpty);
      },
    );

    test(
      'sign-out clears the app at once and ends the backend session',
      () async {
        final auth = _FakeAuth();
        final container = _container(auth);
        final session = container.read(sessionProvider.notifier);
        await session.signIn('a', 'b');
        final done = session.signOut();
        expect(container.read(sessionProvider), isNull);
        expect(container.read(currentProfileProvider), isNull);
        await done;
        expect(auth.signOuts, 1);
      },
    );

    test('a session ended by the backend clears the app', () async {
      final auth = _FakeAuth();
      final container = _container(auth);
      await container.read(sessionProvider.notifier).signIn('a', 'b');
      auth.ended.add(null);
      await pumpEventQueue();
      expect(container.read(sessionProvider), isNull);
      expect(container.read(currentProfileProvider), isNull);
    });
  });

  group('login page', () {
    Future<_FakeAuth> pumpLogin(WidgetTester tester, AuthMode mode) async {
      final auth = _FakeAuth();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authModeProvider.overrideWithValue(mode),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LoginPage(),
          ),
        ),
      );
      return auth;
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'a@kampus.ac.id',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'rahasia');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    testWidgets('backend mode shows no demo accounts and signs in', (
      tester,
    ) async {
      await pumpLogin(tester, AuthMode.supabase);
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('Isi dengan akun demo'), findsNothing);
      await submit(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LoginPage)),
      );
      expect(container.read(sessionProvider), UserRole.admin);
    });

    for (final (reason, text) in [
      (AuthFailureReason.invalidCredentials, 'Email atau kata sandi salah.'),
      (
        AuthFailureReason.accountUnavailable,
        'Akun tidak aktif atau belum disiapkan admin.',
      ),
      (
        AuthFailureReason.rateLimited,
        'Terlalu banyak percobaan masuk. Coba lagi beberapa saat lagi.',
      ),
      (
        AuthFailureReason.network,
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      ),
      (
        AuthFailureReason.unexpected,
        'Terjadi kesalahan saat masuk. Coba lagi.',
      ),
    ]) {
      testWidgets('shows the ${reason.name} message', (tester) async {
        final auth = await pumpLogin(tester, AuthMode.supabase);
        auth.error = AuthFailure(reason);
        await submit(tester);
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('without demo or backend the login stays disabled', (
      tester,
    ) async {
      await pumpLogin(tester, AuthMode.unavailable);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(
        find.text(
          'Konfigurasi Supabase lokal tidak valid. Periksa URL dan key publik.',
        ),
        findsOneWidget,
      );
    });
  });
}
