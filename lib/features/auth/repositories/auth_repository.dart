import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/user_role.dart';

class AuthFailure implements Exception {}

typedef AuthAccount = ({String profileId, UserRole role});

abstract interface class AuthRepository {
  Future<AuthAccount> signIn(String email, String password);
}

/// Demo only. This is not Supabase Auth.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this.db);
  final MockDatabase db;

  @override
  Future<AuthAccount> signIn(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    final match = db.profiles.where((p) => p.email == normalized);
    if (match.isEmpty ||
        (!MockDatabase.accounts.containsValue(normalized) &&
            !db.adminCreatedProfiles.contains(match.first.id)) ||
        db.inactiveProfiles.contains(match.first.id) ||
        password != MockDatabase.demoPassword) {
      throw AuthFailure();
    }
    final id = match.first.id;
    return (profileId: id, role: db.userRoles[id]!);
  }
}
