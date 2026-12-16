import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../notifications/pages/notification_page.dart';
import '../../attendance/providers/attendance_providers.dart';
import '../../elearning/models/learning.dart';
import '../../elearning/providers/learning_providers.dart';
import '../../classes/providers/lecturer_providers.dart';

class LecturerDashboard extends ConsumerWidget {
  const LecturerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);

    final attendance = ref.watch(attendanceReportsProvider).asData?.value;
    final now = ref.watch(attendanceClockProvider)();
    final active =
        attendance?.values
            .expand((reports) => reports)
            .where((r) => r.latest.active(now))
            .length ??
        0;
    if (active > 0) ref.watch(attendanceTickProvider);
    final learning = ref.watch(learningRepositoryProvider);
    final items = [
      if (learning != null)
        for (final c in learning.classes()) ...learning.items(c.id),
    ];
    final submissions = [
      if (learning != null && learning.teacher)
        for (final item in items.where(
          (i) => i.kind == LearningKind.assignment,
        ))
          ...learning
              .roster(item)
              .map((r) => r.submission)
              .whereType<Submission>(),
    ];
    final ungraded = submissions.where((s) => s.score == null).length;
    final announcements =
        items
            .where((i) => i.kind == LearningKind.announcement && i.published)
            .toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));
    const bold = TextStyle(fontWeight: FontWeight.w700);
    return ref
        .watch(lecturerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorStateView(
            error: e,
            onRetry: () => ref.invalidate(lecturerProvider),
          ),
          data: (d) {
            final today = [
              for (final c in d.activeClasses)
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
                          stat(l.classes, d.activeClasses.length),
                          stat(
                            l.studentList,
                            d.activeClasses.fold(
                              0,
                              (sum, c) => sum + c.students.length,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppCard(
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.dashSessions),
                            subtitle: Text('$active'),
                            onTap: () => context.go('/attendance'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.learnRoster),
                            subtitle: Text(
                              '${submissions.length} · ${l.dashTasks} $ungraded',
                            ),
                            onTap: () => context.go('/elearning'),
                          ),
                          if (announcements.isNotEmpty)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(l.learnAnnouncement),
                              subtitle: Text(announcements.first.title),
                              onTap: () => context.go(
                                Uri(
                                  path: '/elearning',
                                  queryParameters: {
                                    'ref': announcements.first.id,
                                  },
                                ).toString(),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SectionTitle(
                      l.teachingToday,
                      action: l.seeAll,
                      onAction: () => context.go('/schedule'),
                    ),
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
