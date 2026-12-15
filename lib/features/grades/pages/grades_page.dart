import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/models/academic_models.dart';
import '../../academic/providers/academic_providers.dart';
import '../widgets/grade_list.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({super.key});
  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AcademicView((data) {
      final terms = data.grades.map((g) => g.semester).toSet().toList()..sort();
      if (terms.isEmpty) return Center(child: Text('${l.khs} —'));
      final term = terms.contains(_selected) ? _selected! : terms.reduce(max);
      List<GradeRow> of(int s) =>
          data.grades.where((g) => g.semester == s).toList();
      final rows = of(term);
      final credits = data.grades
          .where((g) => g.passed)
          .fold(0, (sum, g) => sum + g.credits);
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          BlueBanner(
            '${l.ipk} ${gpaOf(data.grades).toStringAsFixed(2)}',
            subtitle: '${l.totalCredits}: $credits',
          ),
          SectionTitle(l.trend),
          for (final s in terms)
            Row(
              children: [
                SizedBox(width: 96, child: Text('Semester $s')),
                Expanded(
                  child: LinearProgressIndicator(
                    value: gpaOf(of(s)) / 4,
                    minHeight: 10,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(gpaOf(of(s)).toStringAsFixed(2)),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final s in terms.reversed)
                ChoiceChip(
                  label: Text('Semester $s'),
                  selected: s == term,
                  onSelected: (_) => setState(() => _selected = s),
                ),
            ],
          ),
          SectionTitle(l.khs),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              '${rows.fold(0, (sum, g) => sum + g.credits)} ${l.credits}, ${l.ips} ${gpaOf(rows).toStringAsFixed(2)}',
            ),
          ),
          GradeList(rows),
        ],
      );
    });
  }
}
