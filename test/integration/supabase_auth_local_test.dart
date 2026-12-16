import 'dart:io';

import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/auth/repositories/supabase_auth_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the Auth adapter against the local Supabase stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/auth_local.ps1 creates
/// temporary accounts, passes them in through the environment, runs this file
/// and deletes the accounts again.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null ? 'Run supabase/tests/auth_local.ps1' : false;
  String email(String kind) => env['KAMPUSONE_AUTH_$kind']!;
  String password() => env['KAMPUSONE_AUTH_PASSWORD']!;

  late SupabaseClient client;
  late SupabaseAuthRepository auth;

  setUp(() {
    if (url == null) return;
    client = SupabaseClient(
      url,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    auth = SupabaseAuthRepository(client);
  });
  tearDown(() async {
    if (url != null) await client.dispose();
  });

  Matcher fails(AuthFailureReason reason) =>
      throwsA(isA<AuthFailure>().having((f) => f.reason, 'reason', reason));

  group('Supabase Auth lokal', skip: skip, () {
    test('active student signs in, restores and signs out', () async {
      final account = await auth.signIn(
        email('STUDENT').toUpperCase(),
        password(),
      );
      expect(account.role, UserRole.student);
      expect(account.profile?.fullName, 'Uji Auth Mahasiswa');
      expect(account.profile?.email, email('STUDENT'));
      final refreshToken = client.auth.currentSession!.refreshToken!;

      expect((await auth.restoreSession())?.profileId, account.profileId);

      final ended = auth.sessionEnded.first;
      await auth.signOut();
      await ended.timeout(const Duration(seconds: 5));
      expect(client.auth.currentSession, isNull);
      expect(await auth.restoreSession(), isNull);

      // Logout also revoked the session on the server.
      final other = SupabaseClient(
        url!,
        env['KAMPUSONE_LOCAL_KEY']!,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(other.dispose);
      await expectLater(
        other.auth.setSession(refreshToken),
        throwsA(isA<AuthException>()),
      );
    });

    test('admin profile maps to the admin role', () async {
      final account = await auth.signIn(email('ADMIN'), password());
      expect(account.role, UserRole.admin);
      await auth.signOut();
    });

    test('wrong password is refused without a session', () async {
      await expectLater(
        auth.signIn(email('STUDENT'), '${password()}-salah'),
        fails(AuthFailureReason.invalidCredentials),
      );
      expect(client.auth.currentSession, isNull);
    });

    test('inactive profile is refused and its session dropped', () async {
      await expectLater(
        auth.signIn(email('INACTIVE'), password()),
        fails(AuthFailureReason.accountUnavailable),
      );
      expect(client.auth.currentSession, isNull);
    });

    test('academic profile is required for a student', () async {
      await expectLater(
        auth.signIn(email('NOACADEMIC'), password()),
        fails(AuthFailureReason.academicIdentityMissing),
      );
      expect(client.auth.currentSession, isNull);
    });

    test('Auth user without a campus profile is refused', () async {
      await expectLater(
        auth.signIn(email('NOPROFILE'), password()),
        fails(AuthFailureReason.accountUnavailable),
      );
      expect(client.auth.currentSession, isNull);
    });
  });
}
