import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('route guard enforces session and role', () {
    expect(guard(null, '/dashboard'), '/login');
    expect(guard(UserRole.student, '/login'), '/dashboard');
    expect(guard(UserRole.lecturer, '/finance'), '/unauthorized');
    expect(guard(UserRole.student, '/finance'), isNull);
  });

  test('demo sign in accepts only valid credentials', () async {
    final auth = MockAuthRepository(MockDatabase());
    final email = MockDatabase.accounts[UserRole.student]!;
    final account = await auth.signIn(email, MockDatabase.demoPassword);
    expect(account.role, UserRole.student);
    await expectLater(
        auth.signIn(email, 'wrong'), throwsA(isA<AuthFailure>()));
  });

  test('dashboard figures follow the grade records', () async {
    final summary =
        await MockDashboardRepository(MockDatabase(), 'pr-student')
            .studentSummary();
    expect(summary.creditsEarned, 96);
    expect(summary.gpa, closeTo(3.82, 0.005));
    expect(summary.semester, 5);
  });
}
