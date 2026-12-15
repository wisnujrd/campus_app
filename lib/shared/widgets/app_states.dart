import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/nav_items.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/app_localizations.dart';

/// Shared empty, error and informational state.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.message,
    this.title,
    this.action,
  });
  final IconData icon;
  final String message;
  final String? title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            if (title != null) Text(title!, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ComingSoonView extends StatelessWidget {
  const ComingSoonView({super.key, required this.item});
  final NavItem item;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MessageView(
      icon: item.icon,
      title: item.label(l),
      message: l.comingSoon,
    );
  }
}

class UnauthorizedView extends StatelessWidget {
  const UnauthorizedView({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MessageView(
      icon: Icons.lock_outline,
      message: l.unauthorized,
      action: FilledButton(
        onPressed: () => context.go('/dashboard'),
        child: Text(l.backHome),
      ),
    );
  }
}
