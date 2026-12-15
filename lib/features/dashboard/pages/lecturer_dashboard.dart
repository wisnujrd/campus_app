import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../notifications/pages/notification_page.dart';
import '../../classes/providers/lecturer_providers.dart';

class LecturerDashboard extends ConsumerWidget {
  const LecturerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);

    const bold = TextStyle(fontWeight: FontWeight.w700);
    return ref
        .watch(lecturerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (d) {
            final today = [
              for (final c in d.classes)
                if (c.info.day == d.now.weekday) c.info,
            ];
            Widget stat(String label, int value) => Expanded(
              child: Column(
                children: [
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
            );
            final menu = [
              (Icons.groups_outlined, l.classes, '/classes'),
              (Icons.qr_code_scanner, l.attendance, '/attendance'),
              (Icons.menu_book_outlined, l.elearning, '/elearning'),
            ];
            return SingleChildScrollView(
              child: HeaderStack(
                header: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l.hello}, ${d.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'NIDN ${d.nidn}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      tooltip: l.notifications,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white24,
                      ),
                      color: Colors.white,
                      icon: const NotificationBell(),
                      onPressed: () => context.go('/notifications'),
                    ),
                  ],
                ),
                overlap: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      onTap: () => context.go('/classes'),
                      child: Row(
                        children: [
                          stat(l.classes, d.classes.length),
                          stat(l.studentList, d.studentCount),
                        ],
                      ),
                    ),
                    SectionTitle(l.teachingToday),
                    if (today.isEmpty) Text(l.noClass),
                    for (final c in today)
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: bold),
                            Text('${c.start} - ${c.end}, ${l.room} ${c.room}'),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    LayoutBuilder(
                      builder: (context, box) => Wrap(
                        runSpacing: AppSpacing.md,
                        children: [
                          for (final (icon, label, path) in menu)
                            SizedBox(
                              width: box.maxWidth / menu.length,
                              child: InkWell(
                                onTap: () => context.go(path),
                                child: Column(
                                  children: [
                                    ServiceIcon(icon),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      label,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
  }
}
