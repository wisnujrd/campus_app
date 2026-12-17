import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/providers/app_providers.dart';

typedef CampusAccount = ({
  String id,
  String name,
  String role,
  bool active,
  String program,
  String identifier,
  int? cohort,
});

class AccountRepository {
  AccountRepository(this._client);
  final SupabaseClient _client;
  static const timeout = Duration(seconds: 15);

  Future<List<CampusAccount>> accounts() async {
    final profiles = await _client
        .from('profiles')
        .select('id,full_name,role,active')
        .inFilter('role', ['student', 'lecturer'])
        .order('full_name')
        .timeout(timeout);
    final academic = await Future.wait([
      _client
          .from('students')
          .select('id,program_id,nim,entry_year')
          .timeout(timeout),
      _client.from('lecturers').select('id,program_id,nidn').timeout(timeout),
    ]);
    final byId = {
      for (final group in academic)
        for (final row in group) row['id']: row,
    };
    return [
      for (final row in profiles)
        if (byId[row['id']] case final details?)
          (
            id: row['id'] as String,
            name: row['full_name'] as String,
            role: row['role'] as String,
            active: row['active'] as bool,
            program: details['program_id'] as String,
            identifier: (details['nim'] ?? details['nidn']) as String,
            cohort: details['entry_year'] as int?,
          ),
    ];
  }

  Future<Map<String, String>> programs() async {
    final rows = await _client
        .from('study_programs')
        .select('id,name')
        .order('name')
        .timeout(timeout);
    return {for (final row in rows) row['id'] as String: row['name'] as String};
  }

  Future<void> update(Map<String, Object?> data) async {
    await _client.functions
        .invoke('campus-accounts', body: data)
        .timeout(timeout);
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(supabaseClientProvider)!);
});

final accountsProvider = FutureProvider.autoDispose<List<CampusAccount>>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(accountRepositoryProvider).accounts();
});

final accountProgramsProvider = FutureProvider.autoDispose<Map<String, String>>(
  (ref) {
    ref.watch(sessionProvider);
    return ref.watch(accountRepositoryProvider).programs();
  },
);
