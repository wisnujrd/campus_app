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
  bool _trend = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AcademicView((data) {
      final terms = data.grades.map((g) => g.semester).toSet().toList()..sort();
      if (terms.isEmpty) return Center(child: Text('${l.khs} —'));
      final term = terms.contains(_selected) ? _selected! : terms.reduce(max);
      List<GradeRow> of(int s) =>
          data.grades.where((g) => g.semester == s).toList();
      String termLabel(int s) => of(s).first.semesterLabel ?? '$s';
      final rows = of(term);
      final credits = data.grades
          .where((g) => g.passed)
          .fold(0, (sum, g) => sum + g.credits);
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.grades,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: l.trend,
                icon: const Icon(Icons.insights_rounded),
                onPressed: () => setState(() => _trend = !_trend),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: DefaultTextStyle(
              style: const TextStyle(color: Colors.white, fontSize: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.gpaTitle),
                  Text(
                    gpaOf(data.grades).toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Divider(color: Colors.white24),
                  Row(
                    children: [
                      for (final (label, value) in [
                        ('${l.ips} · ${rows.first.semesterLabel ?? 'S$term'}', gpaOf(rows).toStringAsFixed(2)),
                        (l.totalCredits, '$credits'),
                        (l.classes, '${data.enrolled.length}'),
                      ])
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label),
                              Text(
                                value,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_trend) ...[
            SectionTitle(l.trend),
            AppCard(
              child: Column(
                children: [
                  for (final s in terms)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 96,
                            child: Text('${l.profileTerm} ${termLabel(s)}'),
                          ),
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
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                for (final s in terms.reversed)
                  ChoiceChip(
                    label: Text(
                      '${l.profileTerm} ${termLabel(s)}',
                      style: TextStyle(
                        color: s == term
                            ? Theme.of(context).colorScheme.onPrimary
                            : null,
                      ),
                    ),
                    selectedColor: Theme.of(context).colorScheme.primary,
                    shape: const StadiumBorder(),
                    selected: s == term,
                    onSelected: (_) => setState(() => _selected = s),
                  ),
              ],
            ),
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
