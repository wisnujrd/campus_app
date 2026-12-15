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
    Widget entry(GradeRow r) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${r.code} · ${r.credits} ${l.credits} · ${r.score.round()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StatusChip(
            r.letter,
            color: !r.passed
                ? AppColors.danger
                : r.point >= 4
                ? AppColors.success
                : AppColors.blueLight,
          ),
        ],
      ),
    );
    if (rows.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 640) {
          return CardGrid(
            children: [for (final row in rows) AppCard(child: entry(row))],
          );
        }
        return AppCard(
          child: Column(
            children: [
              for (final row in rows) ...[
                if (row != rows.first) const Divider(height: 1),
                entry(row),
              ],
            ],
          ),
        );
      },
    );
  }
}
