import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/models/academic_models.dart';

class GradeList extends StatelessWidget {
  const GradeList(this.rows, {super.key});
  final List<GradeRow> rows;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(children: [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                        '${r.code}, ${r.credits} ${l.credits}, ${r.score.round()}'),
                  ],
                ),
              ),
              StatusChip(r.letter,
                  color: r.point >= 4 ? AppColors.success : AppColors.blueLight),
            ]),
          ),
        ),
    ]);
  }
}
