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
      return CampusPage(
        title: l.schedule,
        subtitle: DateFormat.yMMMM(locale).format(data.now),
        trailing: IconButton(
          tooltip: MaterialLocalizations.of(context).datePickerHelpText,
          icon: const Icon(Icons.calendar_month_outlined, color: Colors.white),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              firstDate: date(1),
              lastDate: date(5),
              initialDate: date(selected),
            );
            if (!mounted || picked == null) return;
            setState(() {
              _day = picked.weekday;
              _weekly = false;
            });
          },
        ),
        bottom: _weekly
            ? null
            : Row(
                children: [
                  for (var d = 1; d <= 5; d++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Material(
                          color: d == selected
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: Semantics(
                            selected: d == selected,
                            button: true,
                            child: InkWell(
                              onTap: () => setState(() => _day = d),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: DefaultTextStyle(
                                  style: TextStyle(
                                    color: d == selected
                                        ? AppColors.blue
                                        : Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        DateFormat.E(locale).format(date(d)),
                                      ),
                                      Text(
                                        '${date(d).day}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
        children: [
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l.daily)),
              ButtonSegment(value: true, label: Text(l.weekly)),
            ],
            selected: {_weekly},
            onSelectionChanged: (v) => setState(() => _weekly = v.first),
          ),
          for (var d = 1; d <= 5; d++)
            if (_weekly || d == selected) ...[
              SectionTitle(DateFormat.MMMMEEEEd(locale).format(date(d))),
              if (!data.enrolled.any((c) => c.day == d)) Text(l.noClass),
              for (final c
                  in data.enrolled.where((c) => c.day == d).toList()
                    ..sort((a, b) => a.start.compareTo(b.start)))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            StatusChip(
                              d != data.now.weekday
                                  ? l.scheduled
                                  : clock.compareTo(c.end) > 0
                                  ? l.done
                                  : clock.compareTo(c.start) >= 0
                                  ? l.ongoing
                                  : l.next,
                              color:
                                  d == data.now.weekday &&
                                      clock.compareTo(c.start) >= 0 &&
                                      clock.compareTo(c.end) <= 0
                                  ? AppColors.success
                                  : AppColors.blue,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${c.start} – ${c.end} · ${l.room} ${c.room}\n${c.lecturer}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () => context.go('/attendance'),
                              child: Text(l.attendance),
                            ),
                            TextButton(
                              onPressed: () => context.go('/elearning'),
                              child: Text(l.materials),
                            ),
                          ],
                        ),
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
