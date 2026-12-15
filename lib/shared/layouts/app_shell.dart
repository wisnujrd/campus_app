import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/router/nav_items.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/app_localizations.dart';
import '../providers/app_providers.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(sessionProvider);
    if (role == null) return const SizedBox.shrink();
    final items = navItems.where((i) => i.roles.contains(role)).toList();
    final width = MediaQuery.sizeOf(context).width;
    final phone = width < AppBreakpoints.tablet;
    final desktop = width >= AppBreakpoints.desktop;
    final compact = !desktop || _collapsed;
    final primary = [
      for (final path in (phone ? primaryPaths(role) : sidebarPaths(role)))
        items.firstWhere((i) => i.path == path),
    ];
    final selectedPath =
        phone && const ['/grades', '/study-plan'].contains(widget.path)
        ? '/academic'
        : widget.path;
    final found = primary.indexWhere((i) => i.path == selectedPath);
    final surface = Theme.of(context).colorScheme.surface;

    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth:
              const [
                '/profile',
                '/settings',
                '/schedule',
                '/study-plan',
                '/classes',
              ].contains(widget.path)
              ? 800
              : AppBreakpoints.content,
        ),
        child: widget.child,
      ),
    );

    final Widget page = phone
        ? Scaffold(
            body: widget.path == '/dashboard'
                ? content
                : SafeArea(child: content),
            bottomNavigationBar: NavigationBar(
              selectedIndex: found < 0
                  ? primary.indexWhere((i) => i.path == '/profile')
                  : found,
              onDestinationSelected: (i) => context.go(primary[i].path),
              destinations: [
                for (final item in primary)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    label: item.label(l),
                  ),
              ],
            ),
          )
        : Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  Material(
                    color: surface,
                    child: SizedBox(
                      width: compact ? 72 : 240,
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        children: [
                          if (desktop)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: l.collapse,
                                icon: const Icon(Icons.menu),
                                onPressed: () =>
                                    setState(() => _collapsed = !_collapsed),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.school_rounded,
                                  size: 30,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                if (!compact) ...[
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      l.appName,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const Divider(),
                          for (final item in primary)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xs,
                              ),
                              child: compact
                                  ? IconButton(
                                      tooltip: item.label(l),
                                      isSelected: item.path == widget.path,
                                      style: IconButton.styleFrom(
                                        backgroundColor:
                                            item.path == widget.path
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.primaryContainer
                                            : null,
                                      ),
                                      icon: Icon(item.icon),
                                      onPressed: () => context.go(item.path),
                                    )
                                  : ListTile(
                                      selected: item.path == widget.path,
                                      selectedTileColor: Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.control,
                                        ),
                                      ),
                                      leading: Icon(item.icon),
                                      title: Text(item.label(l)),
                                      selectedColor: Theme.of(
                                        context,
                                      ).colorScheme.onPrimaryContainer,
                                      onTap: () => context.go(item.path),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          );

    return AppConfig.demoMode
        ? Banner(
            message: 'DEMO',
            location: BannerLocation.bottomEnd,
            child: page,
          )
        : page;
  }
}
