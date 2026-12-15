import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/providers/academic_providers.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  int? _day;
  bool _weekly = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    return AcademicView((data) {
      final selected = _day ?? data.now.weekday.clamp(1, 5);
      final monday = data.now.subtract(Duration(days: data.now.weekday - 1));
      DateTime date(int day) => monday.add(Duration(days: day - 1));
      final clock = DateFormat('HH:mm').format(data.now);
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          BlueBanner(l.schedule,
              subtitle: DateFormat.yMMMM(locale).format(data.now)),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.daily)),
              ButtonSegment(value: true, label: Text(l.weekly)),
            ],
            selected: {_weekly},
            onSelectionChanged: (v) => setState(() => _weekly = v.first),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!_weekly)
            Wrap(spacing: AppSpacing.sm, children: [
              for (var d = 1; d <= 5; d++)
                ChoiceChip(
                  label: Text(DateFormat('E d', locale).format(date(d))),
                  selected: d == selected,
                  onSelected: (_) => setState(() => _day = d),
                ),
            ]),
          for (var d = 1; d <= 5; d++)
            if (_weekly || d == selected) ...[
              SectionTitle(DateFormat.MMMMEEEEd(locale).format(date(d))),
              if (!data.enrolled.any((c) => c.day == d)) Text(l.noClass),
              for (final c in data.enrolled.where((c) => c.day == d).toList()
                ..sort((a, b) => a.start.compareTo(b.start)))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                            '${c.start} - ${c.end}, ${l.room} ${c.room}\n${c.lecturer}'),
                        const SizedBox(height: AppSpacing.sm),
                        StatusChip(d != data.now.weekday
                            ? l.scheduled
                            : clock.compareTo(c.end) > 0
                                ? l.done
                                : clock.compareTo(c.start) >= 0
                                    ? l.ongoing
                                    : l.next),
                        Wrap(children: [
                          TextButton(
                            onPressed: () => context.go('/attendance'),
                            child: Text(l.attendance),
                          ),
                          TextButton(
                            onPressed: () => context.go('/elearning'),
                            child: Text(l.materials),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
            ],
        ],
      );
    });
  }
}
