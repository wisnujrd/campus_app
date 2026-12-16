import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/nav_items.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/ui.dart';
import '../providers/academic_profile_provider.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(sessionProvider);
    if (role == null) return const SizedBox.shrink();
    final main = primaryPaths(role);
    final profile = ref.watch(currentProfileProvider);
    final academic = ref.watch(academicProfileProvider);
    return CampusPage(
      title: profile?.fullName ?? l.profile,
      leading: const CircleAvatar(
        radius: 28,
        backgroundColor: Colors.white24,
        child: Icon(Icons.person_outline, color: Colors.white, size: 32),
      ),
      subtitle: switch (role) {
        UserRole.student => l.student,
        UserRole.lecturer => l.lecturer,
        UserRole.admin => l.admin,
      },
      children: [
        SectionTitle(l.profile),
        if (profile != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.email),
                  subtitle: Text(profile.email),
                ),
                if (academic != null) ...[
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(role == UserRole.student ? 'NIM' : 'NIDN'),
                    subtitle: Text(academic.identifier),
                  ),
                  if (academic.program != null)
                    Text('${l.profileProgram} · ${academic.program}'),
                  if (academic.cohort != null)
                    Text('${l.profileCohort} · ${academic.cohort}'),
                  if (academic.semester != null)
                    Text('${l.profileTerm} · ${academic.semester}'),
                  if (role == UserRole.lecturer) ...[
                    SectionTitle(l.profileTeaching),
                    if (academic.classes.isEmpty) Text(l.noClass),
                    for (final title in academic.classes) Text(title),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    l.profileReadOnly,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        SectionTitle(l.settings),
        for (final item in navItems)
          if (sidebarPaths(role).contains(item.path) &&
              !main.contains(item.path))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                onTap: () => context.go(item.path),
                child: Row(
                  children: [
                    ServiceIcon(item.icon),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.label(l))),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
        ExpansionTile(
          leading: const Icon(Icons.apps_rounded),
          title: Text(l.more),
          subtitle: Text(l.comingSoon),
          children: [
            for (final item in navItems)
              if (item.roles.contains(role) &&
                  !sidebarPaths(role).contains(item.path))
                ListTile(
                  leading: Icon(item.icon),
                  title: Text(item.label(l)),
                  onTap: () => context.go(item.path),
                ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          icon: const Icon(Icons.logout),
          label: Text(l.logout),
        ),
      ],
    );
  }
}
