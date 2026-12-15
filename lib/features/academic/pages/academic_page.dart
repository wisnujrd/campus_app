import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../grades/widgets/grade_list.dart';
import '../models/academic_models.dart';
import '../providers/academic_providers.dart';

class AcademicPage extends StatelessWidget {
  const AcademicPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final services = [
      (Icons.fact_check_outlined, l.studyPlan, '/study-plan'),
      (Icons.account_balance_wallet_outlined, l.finance, '/finance'),
      (Icons.stacked_line_chart, l.grades, '/grades'),
      (Icons.description_outlined, l.administration, '/administration'),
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
            Text(label, textAlign: TextAlign.center),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          BlueBanner(l.academic),
          AppCard(
            child: Row(
              children: [
                stat(l.ipk, gpaOf(data.grades).toStringAsFixed(2)),
                stat(l.ips, gpaOf(rows).toStringAsFixed(2)),
                stat(l.totalCredits, '$credits'),
              ],
            ),
          ),
          SectionTitle(l.services),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (icon, label, path) in services)
                  SizedBox(
                    width: (box.maxWidth - AppSpacing.sm) / 2,
                    child: AppCard(
                      onTap: () => context.go(path),
                      child: Column(
                        children: [
                          Icon(
                            icon,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          Text(label, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SectionTitle(l.lastGrades),
          GradeList(rows),
        ],
      );
    });
  }
}
