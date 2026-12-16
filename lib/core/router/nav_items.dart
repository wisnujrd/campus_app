import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/models/user_role.dart';

class NavItem {
  const NavItem(
    this.path,
    this.icon,
    this.label, [
    this.roles = UserRole.values,
  ]);
  final String path;
  final IconData icon;
  final String Function(AppLocalizations) label;
  final List<UserRole> roles;
}

const _student = [UserRole.student];
const _studentAdmin = [UserRole.student, UserRole.admin];
const _campus = [UserRole.student, UserRole.lecturer];

/// Secondary and planned services remain in Profile.
List<String> primaryPaths(UserRole role) => switch (role) {
  UserRole.student => [
    '/dashboard',
    '/schedule',
    '/elearning',
    '/academic',
    '/profile',
  ],
  UserRole.lecturer => ['/dashboard', '/classes', '/attendance', '/profile'],
  UserRole.admin => ['/dashboard', '/profile', '/settings'],
};

List<String> sidebarPaths(UserRole role) => [
  for (final path in primaryPaths(role)) ...[
    if (role == UserRole.student && path == '/profile') ...[
      '/attendance',
      '/study-plan',
      '/grades',
      '/finance',
    ],
    path,
  ],
  if (role == UserRole.lecturer) ...['/schedule', '/elearning'],
  if (role == UserRole.admin) '/administration',
  '/notifications',
  if (role != UserRole.admin) '/settings',
];

final navItems = <NavItem>[
  NavItem('/dashboard', Icons.home_outlined, (l) => l.dashboard),
  NavItem('/classes', Icons.groups_outlined, (l) => l.classes, const [
    UserRole.lecturer,
  ]),
  NavItem('/schedule', Icons.calendar_month_outlined, (l) => l.schedule),
  NavItem('/elearning', Icons.local_library_outlined, (l) => l.elearning),
  NavItem('/academic', Icons.school_outlined, (l) => l.academic, _studentAdmin),
  NavItem(
    '/study-plan',
    Icons.fact_check_outlined,
    (l) => l.studyPlan,
    _studentAdmin,
  ),
  NavItem('/grades', Icons.stacked_line_chart, (l) => l.grades),
  NavItem('/attendance', Icons.qr_code_scanner, (l) => l.attendance, _campus),
  NavItem(
    '/finance',
    Icons.account_balance_wallet_outlined,
    (l) => l.finance,
    _studentAdmin,
  ),
  NavItem(
    '/administration',
    Icons.description_outlined,
    (l) => l.administration,
  ),
  NavItem(
    '/notifications',
    Icons.notifications_outlined,
    (l) => l.notifications,
  ),
  NavItem('/assessment', Icons.assignment_outlined, (l) => l.assessment),
  NavItem('/discussion', Icons.forum_outlined, (l) => l.discussion),
  NavItem('/thesis', Icons.history_edu_outlined, (l) => l.thesis),
  NavItem(
    '/portfolio',
    Icons.workspace_premium_outlined,
    (l) => l.portfolio,
    _student,
  ),
  NavItem('/intelligence', Icons.auto_awesome_outlined, (l) => l.intelligence),
  NavItem('/settings', Icons.settings_outlined, (l) => l.settings),
  NavItem('/profile', Icons.person_outline, (l) => l.profile),
];
