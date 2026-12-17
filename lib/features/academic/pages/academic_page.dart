import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../../shared/providers/app_providers.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../finance/pages/payment_page.dart';
import '../../grades/widgets/grade_list.dart';
import '../models/academic_models.dart';
import '../providers/academic_providers.dart';

class AcademicPage extends ConsumerWidget {
  const AcademicPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(supabaseClientProvider) == null
        ? ref.watch(studentSummaryProvider).asData?.value
        : null;
    final l = AppLocalizations.of(context);
    final services = [
      (Icons.fact_check_outlined, l.studyPlan, '/study-plan'),
      (Icons.calendar_month_outlined, l.schedule, '/schedule'),
      (Icons.stacked_line_chart, l.grades, '/grades'),
      (Icons.menu_book_outlined, l.elearning, '/elearning'),
    ];
    return AcademicView((data) {
      final last = data.grades.isEmpty
          ? null
          : data.grades.map((g) => g.semester).reduce(max);
      final rows = data.grades.where((g) => g.semester == last).toList();
      final credits = data.grades
          .where((g) => g.passed)
          .fold(0, (sum, g) => sum + g.credits);
      Widget stat(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                color: label == l.ipk
                    ? Theme.of(context).colorScheme.primary
                    : null,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
      return CampusPage(
        title: l.academic,
        subtitle: summary == null
            ? null
            : '${summary.studyProgram} · Semester ${summary.semester}',
        overlap: true,
        children: [
          AppCard(
            child: Row(
              children: [
                stat(l.ipk, gpaOf(data.grades).toStringAsFixed(2)),
                stat(l.ips, gpaOf(rows).toStringAsFixed(2)),
                stat(
                  l.totalCredits,
                  summary == null
                      ? '$credits'
                      : '$credits/${summary.creditsRequired}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const TuitionLink(),
          SectionTitle(l.services),
          CardGrid(
            minWidth: 136,
            maxColumns: 4,
            children: [
              for (final (icon, label, path) in services)
                AppCard(
                  onTap: () => context.go(path),
                  child: Row(
                    children: [
                      ServiceIcon(icon),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SectionTitle(
            l.lastGrades,
            action: l.seeAll,
            onAction: () => context.go('/grades'),
          ),
          GradeList(rows),
        ],
      );
    });
  }
}
