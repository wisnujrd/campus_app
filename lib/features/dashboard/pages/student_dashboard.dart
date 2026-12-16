import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/models/academic_models.dart';
import '../../academic/providers/academic_providers.dart';
import '../../administration/pages/letter_page.dart';
import '../../attendance/providers/attendance_providers.dart';
import '../../notifications/providers/campus_services.dart';
import '../../elearning/models/learning.dart';
import '../../elearning/providers/learning_providers.dart';
import '../../finance/pages/payment_page.dart';
import '../../notifications/pages/notification_page.dart';
import '../providers/dashboard_provider.dart';

class StudentDashboard extends ConsumerWidget {
  const StudentDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final academic = ref.watch(academicProvider).asData?.value;
    final terms = academic?.grades.map((g) => g.semester).toList() ?? [];
    final latest = terms.fold(0, (a, b) => a > b ? a : b);
    final termGrades =
        academic?.grades.where((g) => g.semester == latest) ??
        const <GradeRow>[];
    final plan = switch (academic?.planStatus) {
      'submitted' => l.submitted,
      'approved' => l.approved,
      'rejected' => l.rejected,
      'revision_required' => l.revision,
      'draft' => l.draft,
      _ => l.dashPlanMissing,
    };
    final letter = ref.watch(letterRepositoryProvider)?.list().firstOrNull;
    final attendance = ref.watch(attendanceReportsProvider).asData?.value;
    final attendanceNow = ref.watch(attendanceClockProvider)();
    final sessions =
        attendance?.values
            .expand((r) => r)
            .where((r) => r.latest.active(attendanceNow))
            .length ??
        0;
    if (sessions > 0) ref.watch(attendanceTickProvider);
    final learning = ref.watch(learningRepositoryProvider);
    final now = learning?.now();
    final upcoming = <LearningItem>[
      if (learning != null && now != null)
        for (final course in learning.classes())
          ...learning
              .items(course.id)
              .where(
                (i) =>
                    i.kind == LearningKind.assignment &&
                    i.deadline!.isAfter(now) &&
                    i.deadline!.difference(now) <= const Duration(days: 7) &&
                    learning.submission(i) == null,
              ),
    ]..sort((a, b) => a.deadline!.compareTo(b.deadline!));
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    const bold = TextStyle(fontWeight: FontWeight.w700);
    const white = TextStyle(color: Colors.white);

    return ref
        .watch(studentSummaryProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorStateView(
            error: e,
            onRetry: () => ref.invalidate(studentSummaryProvider),
          ),
          data: (d) {
            Widget round(IconData icon, String tip, String path) =>
                IconButton.filled(
                  tooltip: tip,
                  style: IconButton.styleFrom(backgroundColor: Colors.white24),
                  color: Colors.white,
                  icon: path == '/notifications'
                      ? const NotificationBell()
                      : Icon(icon),
                  onPressed: () => context.go(path),
                );
            final header = Row(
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
                        '${l.hello}, ${d.fullName}',
                        style: text.titleMedium?.merge(white).merge(bold),
                      ),
                      Text(
                        '${d.studyProgram}, ${l.profileTerm} ${d.semester}',
                        style: text.bodySmall?.merge(white),
                      ),
                    ],
                  ),
                ),
                round(
                  Icons.notifications_outlined,
                  l.notifications,
                  '/notifications',
                ),
              ],
            );
            final gpa = AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.gpaTitle, style: text.bodySmall),
                  Text(
                    '${l.ipk} ${academic?.grades.isEmpty == true ? '—' : d.gpa.toStringAsFixed(2)}',
                    style: text.headlineSmall?.merge(bold),
                  ),
                  const Divider(),
                  Row(
                    children: [
                      Expanded(child: Text(l.creditProgress)),
                      Text(
                        '${d.creditsEarned} / ${d.creditsRequired} ${l.credits}',
                        style: bold,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LinearProgressIndicator(
                    value: d.creditsEarned / d.creditsRequired,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            );
            final bill = d.billDueInDays == null
                ? null
                : AppCard(
                    borderColor: scheme.primary.withValues(alpha: .18),
                    color: scheme.brightness == Brightness.light
                        ? AppColors.softBlue
                        : null,
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l.billDue(d.billDueInDays!),
                            style: text.labelLarge,
                          ),
                        ),
                        FilledButton(
                          onPressed: () => context.go('/finance'),
                          child: Text(l.more),
                        ),
                      ],
                    ),
                  );
            final menu = [
              (Icons.fact_check_outlined, l.studyPlan, '/study-plan'),
              (Icons.stacked_line_chart, l.grades, '/grades'),
              (Icons.calendar_month_outlined, l.schedule, '/schedule'),
              (Icons.school_outlined, l.academic, '/academic'),
              (Icons.menu_book_outlined, l.elearning, '/elearning'),
              (Icons.qr_code_scanner, l.attendance, '/attendance'),
            ];
            final quick = LayoutBuilder(
              builder: (context, box) => Wrap(
                runSpacing: AppSpacing.md,
                children: [
                  for (final (icon, label, path) in menu)
                    SizedBox(
                      width: box.maxWidth / 3,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        onTap: () => context.go(path),
                        child: Column(
                          children: [
                            ServiceIcon(icon),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              label,
                              textAlign: TextAlign.center,
                              style: text.labelMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
            final agenda = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  l.today,
                  action: l.seeAll,
                  onAction: () => context.go('/schedule'),
                ),
                if (d.courseName == null)
                  AppCard(child: Text(l.noClass))
                else
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: AppSpacing.sm,
                          children: [
                            Text(
                              d.courseName!,
                              style: text.titleMedium?.merge(bold),
                            ),
                            if (d.ongoing) StatusChip(l.ongoing),
                          ],
                        ),
                        Text('${d.classTime}, ${l.room} ${d.roomCode}'),
                        const SizedBox(height: AppSpacing.md),
                        if (d.ongoing)
                          FilledButton.icon(
                            onPressed: () => context.go('/attendance'),
                            icon: const Icon(Icons.qr_code_scanner),
                            label: Text(l.attendance),
                          ),
                      ],
                    ),
                  ),
                if (d.materialTitle != null) ...[
                  SectionTitle(
                    l.latest,
                    action: l.elearning,
                    onAction: () => context.go('/elearning'),
                  ),
                  AppCard(
                    onTap: () => context.go('/elearning'),
                    child: Row(
                      children: [
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.materialTitle!, style: bold),
                              Text(d.materialInfo, style: text.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
            final main = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bill != null) ...[
                  bill,
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (bill == null) const TuitionLink(paidOnly: true),
                quick,
                SectionTitle(l.dashAcademic),
                AppCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.ips),
                        subtitle: Text(
                          termGrades.isEmpty
                              ? '—'
                              : '${l.profileTerm} $latest · ${gpaOf(termGrades).toStringAsFixed(2)}',
                        ),
                        onTap: () => context.go('/grades'),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.studyPlan),
                        subtitle: Text(plan),
                        onTap: () => context.go('/study-plan'),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.dashSessions),
                        subtitle: Text('$sessions'),
                        onTap: () => context.go('/attendance'),
                      ),
                      if (letter != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l.dashLetter),
                          subtitle: Text(letterStatus(l, letter.status)),
                          onTap: () => context.go(
                            Uri(
                              path: '/administration',
                              queryParameters: {'ref': letter.id},
                            ).toString(),
                          ),
                        ),
                    ],
                  ),
                ),
                if (learning != null) ...[
                  for (final announcement in ([
                    for (final c in learning.classes())
                      ...learning
                          .items(c.id)
                          .where((i) => i.kind == LearningKind.announcement),
                  ]..sort((a, b) => b.updated.compareTo(a.updated))).take(1))
                    ListTile(
                      title: Text(l.learnAnnouncement),
                      subtitle: Text(announcement.title),
                      onTap: () => context.go(
                        Uri(
                          path: '/elearning',
                          queryParameters: {'ref': announcement.id},
                        ).toString(),
                      ),
                    ),
                ],
                if (upcoming.isNotEmpty) ...[
                  SectionTitle(l.learnUpcoming),
                  AppCard(
                    onTap: () => context.go('/elearning'),
                    child: Text(upcoming.first.title),
                  ),
                ],
              ],
            );
            return SingleChildScrollView(
              child: HeaderStack(
                header: header,
                overlap: LayoutBuilder(
                  builder: (context, box) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      gpa,
                      const SizedBox(height: AppSpacing.lg),
                      if (box.maxWidth < 710) ...[
                        main,
                        agenda,
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: main),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(child: agenda),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
  }
}
