import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/nav_items.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/ui.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(sessionProvider);
    if (role == null) return const SizedBox.shrink();
    final main = primaryPaths(role);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionTitle(l.profile),
        if (ref.watch(currentProfileProvider) case final user?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AppCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(user.fullName),
                subtitle: Text(user.email),
              ),
            ),
          ),
        for (final item in navItems)
          if (item.roles.contains(role) && !main.contains(item.path))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                onTap: () => context.go(item.path),
                child: Row(children: [
                  Icon(item.icon, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(item.label(l))),
                  const Icon(Icons.chevron_right),
                ]),
              ),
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
