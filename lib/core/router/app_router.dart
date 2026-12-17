import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/attendance/pages/attendance_page.dart';
import '../../features/administration/pages/letter_page.dart';
import '../../features/notifications/pages/notification_page.dart';
import '../../features/admin/pages/admin_page.dart';
import '../../features/admin/pages/backend_accounts_page.dart';
import '../../features/admin/pages/backend_master_page.dart';
import '../../features/admin/pages/backend_monitor_page.dart';
import '../../features/admin/pages/backend_plans_page.dart';
import '../../features/academic/pages/academic_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/classes/pages/classes_page.dart';
import '../../features/dashboard/pages/lecturer_dashboard.dart';
import '../../features/dashboard/pages/backend_academic_dashboard.dart';
import '../../features/finance/pages/payment_page.dart';
import '../../features/grades/pages/grades_page.dart';
import '../../features/elearning/pages/elearning_page.dart';
import '../../features/elearning/pages/backend_learning_page.dart';
import '../../features/schedule/pages/schedule_page.dart';
import '../../features/study_plan/pages/study_plan_page.dart';
import '../../features/dashboard/pages/student_dashboard.dart';
import '../../features/profile/pages/profile_page.dart';
import '../../features/settings/pages/settings_page.dart';
import '../../shared/layouts/app_shell.dart';
import '../../shared/models/user_role.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/widgets/app_states.dart';
import 'nav_items.dart';

String? guard(UserRole? role, String path) {
  if (role == null) return path == '/login' ? null : '/login';
  if (path == '/login' || path == '/') return '/dashboard';
  final blocked = navItems.any(
    (i) => i.path == path && !i.roles.contains(role),
  );
  return blocked ? '/unauthorized' : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final role = ref.watch(sessionProvider);
  final backend = ref.watch(supabaseClientProvider) != null;
  final router = GoRouter(
    initialLocation: role == null ? '/login' : '/dashboard',
    redirect: (context, state) => guard(role, state.uri.path),
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      ShellRoute(
        builder: (_, state, child) =>
            AppShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/unauthorized',
            builder: (_, __) => const UnauthorizedView(),
          ),
          for (final item in navItems)
            GoRoute(
              path: item.path,
              builder: (_, state) => switch (item.path) {
                '/admin/users' when backend && role == UserRole.admin =>
                  const BackendAccountsPage(),
                '/admin/master' when backend && role == UserRole.admin =>
                  BackendMasterPage(
                    assignments:
                        state.uri.queryParameters['section'] == 'assignments',
                  ),
                '/admin/plans' when backend && role == UserRole.admin =>
                  const BackendPlansPage(),
                '/admin/monitor' when backend && role == UserRole.admin =>
                  const BackendMonitorPage(),
                '/dashboard' when backend => const BackendAcademicDashboard(),
                final path
                    when backend &&
                        !const {
                          '/profile',
                          '/settings',
                          '/schedule',
                          '/study-plan',
                          '/classes',
                          '/grades',
                          '/academic',
                          '/finance',
                          '/administration',
                          '/notifications',
                          '/attendance',
                          '/elearning',
                        }.contains(path) =>
                  const NotConnectedView(),
                '/dashboard' when role == UserRole.admin => const AdminPage(),
                final path
                    when path.startsWith('/admin/') && role == UserRole.admin =>
                  AdminPage(
                    key: ValueKey(path),
                    section: path.split('/').last,
                    reference: state.uri.queryParameters['ref'],
                  ),
                '/dashboard' when role == UserRole.student =>
                  const StudentDashboard(),
                '/elearning'
                    when role == UserRole.student ||
                        role == UserRole.lecturer =>
                  backend
                      ? BackendLearningPage(
                          initialClass: state.uri.queryParameters['class'],
                          reference: state.uri.queryParameters['ref'],
                        )
                      : ElearningPage(
                          reference: state.uri.queryParameters['ref'],
                        ),
                '/attendance'
                    when role == UserRole.student ||
                        role == UserRole.lecturer =>
                  AttendancePage(
                    meetingId: state.uri.queryParameters['meeting'],
                  ),
                '/schedule'
                    when role == UserRole.student ||
                        role == UserRole.lecturer =>
                  const SchedulePage(),
                '/finance' when role == UserRole.student => const PaymentPage(),
                '/finance' when backend => const NotConnectedView(),
                '/grades' when role == UserRole.student => const GradesPage(),
                '/academic' when role == UserRole.student =>
                  const AcademicPage(),
                '/study-plan' when role == UserRole.student =>
                  const StudyPlanPage(),
                '/dashboard' when role == UserRole.lecturer =>
                  const LecturerDashboard(),
                '/classes' when role == UserRole.lecturer =>
                  const ClassesPage(),
                '/administration'
                    when role == UserRole.student || role == UserRole.admin =>
                  LetterPage(reference: state.uri.queryParameters['ref']),
                '/notifications' => const NotificationPage(),
                '/profile' => const ProfilePage(),
                '/settings' => const SettingsPage(),
                _ => ComingSoonView(item: item),
              },
            ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
