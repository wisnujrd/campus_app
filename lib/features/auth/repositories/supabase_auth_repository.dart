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

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this.client);

  final SupabaseClient client;
  static const timeout = Duration(seconds: 15);

  @override
  Future<AuthAccount> signIn(String email, String password) async {
    final identity = await signInIdentity(email, password);
    return (profileId: identity.profile.id, role: identity.role);
  }

  Future<BackendIdentity> signInIdentity(String email, String password) async {
    try {
      final response = await client.auth
          .signInWithPassword(email: email.trim(), password: password)
          .timeout(timeout);
      return await resolve(response.session);
    } on AuthRetryableFetchException {
      rethrow;
    } on AuthException {
      throw AuthFailure();
    }
  }

  Future<BackendIdentity> resolve(Session? session) async {
    if (session == null || session.isExpired) {
      throw const BackendAuthFailure('session');
    }
    final user = session.user;
    final row = await client
        .from('profiles')
        .select('full_name,role,active')
        .eq('id', user.id)
        .maybeSingle()
        .timeout(timeout);
    final role = UserRole.values
        .where((role) => role.name == row?['role'])
        .firstOrNull;
    if (role == null || row?['active'] != true) {
      throw const BackendAuthFailure('profile');
    }
    final profile = Profile(
      user.id,
      row!['full_name'] as String,
      user.email ?? '',
    );
    if (role == UserRole.admin) {
      return (
        profile: profile,
        role: role,
        identifier: null,
        program: null,
        cohort: null,
      );
    }
    final student = role == UserRole.student;
    final identifier = student ? 'nim' : 'nidn';
    final academic = await client
        .from(student ? 'students' : 'lecturers')
        .select(
          '$identifier,${student ? 'entry_year,' : ''}study_programs(name)',
        )
        .eq('id', user.id)
        .maybeSingle()
        .timeout(timeout);
    if (academic == null) throw const BackendAuthFailure('profile');
    return (
      profile: profile,
      role: role,
      identifier: academic[identifier] as String,
      program: (academic['study_programs'] as Map?)?['name'] as String?,
      cohort: academic['entry_year'] as int?,
    );
  }
}

class BackendAuthFailure implements Exception {
  const BackendAuthFailure(this.reason);
  final String reason;
}
