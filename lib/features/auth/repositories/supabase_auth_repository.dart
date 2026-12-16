import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import 'auth_repository.dart';

typedef BackendIdentity = ({
  Profile profile,
  UserRole role,
  String? identifier,
  String? program,
  int? cohort,
});

class BackendProfile extends Profile {
  const BackendProfile(
    super.id,
    super.fullName,
    super.email,
    this.identifier,
    this.program,
    this.cohort,
  );
  final String? identifier, program;
  final int? cohort;
}

/// Supabase Auth, with the campus profile deciding role and status.
///
/// RLS shows a profile only to its own active user. An inactive account and
/// an Auth user without a profile therefore both read as no row.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 20);

  @override
  Future<AuthAccount> signIn(String email, String password) async {
    final User? user;
    try {
      final response = await _client.auth
          .signInWithPassword(
            email: email.trim().toLowerCase(),
            password: password,
          )
          .timeout(_timeout);
      user = response.user;
    } on AuthException catch (error) {
      throw AuthFailure(authFailureReason(error));
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    }
    if (user == null) throw const AuthFailure(AuthFailureReason.unexpected);
    try {
      return await _account(user);
    } on AuthFailure {
      // Do not keep a session that the app refuses to use.
      await signOut();
      rethrow;
    }
  }

  @override
  Future<AuthAccount?> restoreSession() async {
    final session = _client.auth.currentSession;
    final user = session?.user;
    if (user == null) return null;
    try {
      return await _account(user);
    } on AuthFailure catch (failure) {
      // Being offline at launch keeps the stored session for the next try.
      if (failure.reason != AuthFailureReason.network &&
          _client.auth.currentSession?.accessToken == session?.accessToken) {
        await signOut();
      }
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local).timeout(_timeout);
    } on Exception {
      // GoTrue removes the local session before calling the server, so this
      // device is signed out even when that call fails.
    }
  }

  /// GoTrue replays every past auth event to a new listener. An old sign-out
  /// therefore counts only while no session exists at delivery time.
  @override
  Stream<void> get sessionEnded => _client.auth.onAuthStateChange
      .where(
        (change) =>
            change.event == AuthChangeEvent.signedOut &&
            _client.auth.currentSession == null,
      )
      .map((_) {});

  Future<AuthAccount> _account(User user) async {
    final Map<String, dynamic>? row;
    try {
      row = await _client
          .from('profiles')
          .select('id, full_name, role, active')
          .eq('id', user.id)
          .maybeSingle()
          .timeout(_timeout);
    } on PostgrestException {
      throw const AuthFailure(AuthFailureReason.unexpected);
    } on AuthException catch (error) {
      // The client refreshes an expired token before the query.
      throw AuthFailure(authFailureReason(error));
    } on http.ClientException {
      throw const AuthFailure(AuthFailureReason.network);
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    }
    final account = accountFromProfile(row, email: user.email ?? '');
    if (account.profileId != user.id) {
      throw const AuthFailure(AuthFailureReason.unexpected);
    }
    if (account.role == UserRole.admin) return account;
    final student = account.role == UserRole.student;
    final identifier = student ? 'nim' : 'nidn';
    try {
      final academic = await _client
          .from(student ? 'students' : 'lecturers')
          .select(
            '$identifier,${student ? 'entry_year,' : ''}study_programs(name)',
          )
          .eq('id', user.id)
          .maybeSingle()
          .timeout(_timeout);
      if (academic == null ||
          academic[identifier] is! String ||
          (academic[identifier] as String).trim().isEmpty) {
        throw const AuthFailure(AuthFailureReason.academicIdentityMissing);
      }
      final profile = account.profile!;
      return (
        profileId: account.profileId,
        role: account.role,
        profile: BackendProfile(
          profile.id,
          profile.fullName,
          profile.email,
          academic[identifier] as String,
          (academic['study_programs'] as Map?)?['name'] as String?,
          academic['entry_year'] as int?,
        ),
      );
    } on http.ClientException {
      throw const AuthFailure(AuthFailureReason.network);
    } on TimeoutException {
      throw const AuthFailure(AuthFailureReason.network);
    } on PostgrestException {
      throw const AuthFailure(AuthFailureReason.unexpected);
    } on AuthException catch (error) {
      throw AuthFailure(authFailureReason(error));
    }
  }
}

/// Maps a GoTrue error to a login failure without passing its message on.
AuthFailureReason authFailureReason(AuthException error) {
  if (error is AuthRetryableFetchException) {
    // No status means the request never got an answer.
    return error.statusCode == null
        ? AuthFailureReason.network
        : AuthFailureReason.unexpected;
  }
  final code = error.code;
  final status = error.statusCode;
  if (status == '429' || code == 'over_request_rate_limit') {
    return AuthFailureReason.rateLimited;
  }
  if (code == 'invalid_credentials' ||
      code == 'validation_failed' ||
      (code == null && status == '400')) {
    return AuthFailureReason.invalidCredentials;
  }
  if (code == 'email_not_confirmed' || code == 'user_banned') {
    return AuthFailureReason.accountUnavailable;
  }
  return AuthFailureReason.unexpected;
}

/// Explicit adapter for `public.campus_role`. Null marks an unknown role.
UserRole? roleFromBackend(Object? value) => switch (value) {
  'student' => UserRole.student,
  'lecturer' => UserRole.lecturer,
  'admin' => UserRole.admin,
  _ => null,
};

/// Builds the session account from a `profiles` row read under RLS.
AuthAccount accountFromProfile(
  Map<String, dynamic>? row, {
  required String email,
}) {
  if (row == null || row['active'] != true) {
    throw const AuthFailure(AuthFailureReason.accountUnavailable);
  }
  final id = row['id'];
  final name = row['full_name'];
  final role = roleFromBackend(row['role']);
  if (role == null) throw const AuthFailure(AuthFailureReason.invalidRole);
  if (id is! String || name is! String) {
    throw const AuthFailure(AuthFailureReason.unexpected);
  }
  return (profileId: id, role: role, profile: Profile(id, name, email));
}
