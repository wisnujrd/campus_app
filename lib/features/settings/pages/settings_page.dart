import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final titles = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(l.settings, style: titles.headlineSmall),
        const SizedBox(height: AppSpacing.lg),
        Text(l.language, style: titles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'id', label: Text('Indonesia')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {ref.watch(localeProvider).languageCode},
          onSelectionChanged: (v) =>
              ref.read(localeProvider.notifier).set(v.first),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l.theme, style: titles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(l.system)),
            ButtonSegment(value: ThemeMode.light, label: Text(l.light)),
            ButtonSegment(value: ThemeMode.dark, label: Text(l.dark)),
          ],
          selected: {ref.watch(themeModeProvider)},
          onSelectionChanged: (v) =>
              ref.read(themeModeProvider.notifier).set(v.first),
        ),
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: Text(l.notifications),
          onTap: () => context.go('/notifications'),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l.profileAbout),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: l.appName,
            children: [Text(l.tagline)],
          ),
        ),
      ],
    );
  }
}
