import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../providers/dashboard_provider.dart';

class StudentDashboard extends ConsumerWidget {
  const StudentDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    const bold = TextStyle(fontWeight: FontWeight.w700);
    const white = TextStyle(color: Colors.white);

    return ref
        .watch(studentSummaryProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (d) {
            Widget round(IconData icon, String tip, String path) =>
                IconButton.filled(
                  tooltip: tip,
                  style: IconButton.styleFrom(backgroundColor: Colors.white24),
                  color: Colors.white,
                  icon: Icon(icon),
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
                        '${d.studyProgram}, Semester ${d.semester}',
                        style: text.bodySmall?.merge(white),
                      ),
                    ],
                  ),
                ),
                round(
                  Icons.auto_awesome_outlined,
                  l.intelligence,
                  '/intelligence',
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
                  Row(
                    children: [
                      Expanded(child: Text(l.gpaTitle, style: text.bodySmall)),
                      StatusChip(l.active),
                    ],
                  ),
                  Text(
                    'IPK ${d.gpa.toStringAsFixed(2)}',
                    style: text.headlineMedium?.merge(bold),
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
                          child: Text(l.billDue(d.billDueInDays!), style: bold),
                        ),
                        FilledButton(
                          onPressed: () => context.go('/finance'),
                          child: Text(l.pay),
                        ),
                      ],
                    ),
                  );
            final menu = [
              (Icons.fact_check_outlined, l.studyPlan, '/study-plan'),
              (Icons.qr_code_scanner, l.attendance, '/attendance'),
              (Icons.account_balance_wallet_outlined, l.finance, '/finance'),
              (Icons.stacked_line_chart, l.grades, '/grades'),
              (Icons.menu_book_outlined, l.materials, '/elearning'),
              (Icons.description_outlined, l.administration, '/administration'),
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
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                              ),
                              child: Icon(icon, color: scheme.primary),
                            ),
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
                            label: Text(l.scanQr),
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
                quick,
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
                      if (box.maxWidth < 760) ...[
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
