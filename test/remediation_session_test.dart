import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAccounts implements AuthRepository {
  @override
  Future<AuthAccount> signIn(String profile, String unused) async => (
    profileId: profile,
    role: profile.startsWith('pr-lecturer')
        ? UserRole.lecturer
        : UserRole.student,
    profile: null,
  );

  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

void main() {
  test('profile follows same-role session replacement and logout', () async {
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(_TestAccounts())],
    );
    addTearDown(container.dispose);
    final session = container.read(sessionProvider.notifier);
    for (final id in ['pr-student', 'pr-st2', 'pr-lecturer', 'pr-lecturer2']) {
      await session.signIn(id, '');
      expect(container.read(currentProfileProvider)?.id, id);
    }
    await session.signOut();
    expect(container.read(currentProfileProvider), isNull);
  });
}
