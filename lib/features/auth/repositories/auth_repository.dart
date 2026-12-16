import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';

/// Why a sign-in was refused. The login page maps each reason to an ID/EN text.
enum AuthFailureReason {
  invalidCredentials,

  /// Inactive account, or an Auth user without a campus profile.
  accountUnavailable,
  rateLimited,
  network,

  /// Unknown backend answer, including an unknown role (compatibility error).
  unexpected,
}

class AuthFailure implements Exception {
  const AuthFailure([this.reason = AuthFailureReason.invalidCredentials]);
  final AuthFailureReason reason;

  @override
  String toString() => 'AuthFailure(${reason.name})';
}

/// [profile] is the backend snapshot taken at sign-in. Demo accounts leave it
/// null because the demo reads the live mock store.
typedef AuthAccount = ({String profileId, UserRole role, Profile? profile});

abstract interface class AuthRepository {
  Future<AuthAccount> signIn(String email, String password);

  /// Account of a stored session, or null when there is none or it is no
  /// longer valid.
  Future<AuthAccount?> restoreSession();

  Future<void> signOut();

  /// Fires when the session ends, including when the backend ends it.
  Stream<void> get sessionEnded;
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
      throw const AuthFailure();
    }
    final id = match.first.id;
    return (profileId: id, role: db.userRoles[id]!, profile: null);
  }

  /// The demo keeps no session between launches.
  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

/// Used when neither demo mode nor a Supabase config is present.
class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  @override
  Future<AuthAccount> signIn(String email, String password) async =>
      throw const AuthFailure(AuthFailureReason.unexpected);

  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}
