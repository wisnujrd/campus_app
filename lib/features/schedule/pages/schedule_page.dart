import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../academic/repositories/meeting_repository.dart';
import 'meeting_schedule_list.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../academic/models/academic_models.dart';
import '../../classes/pages/class_detail_page.dart';
import '../../classes/providers/lecturer_providers.dart';
import '../../academic/providers/academic_providers.dart';

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});
  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  int? _day;
  bool _weekly = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final lecturer = ref.watch(sessionProvider) == UserRole.lecturer;
    final backend = ref.watch(supabaseClientProvider) != null;
    final planned = ref.watch(plannedMeetingsProvider);
    Widget schedule(DateTime now, List<ClassInfo> scheduled) {
      final meetings = planned.value ?? const <PlannedMeeting>[];
      final classes = meetings.map((m) => m.classId).toSet();
      scheduled = scheduled.where((c) => !classes.contains(c.classId)).toList();
      final lastDay = backend ? 7 : 5;
      final selected = _day ?? now.weekday.clamp(1, lastDay);
      final monday = now.subtract(Duration(days: now.weekday - 1));
      DateTime date(int day) => monday.add(Duration(days: day - 1));
      final clock = DateFormat('HH:mm').format(now);
      return CampusPage(
        title: l.schedule,
        subtitle: DateFormat.yMMMM(locale).format(now),
        trailing: IconButton(
          tooltip: MaterialLocalizations.of(context).datePickerHelpText,
          icon: const Icon(Icons.calendar_month_outlined, color: Colors.white),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              firstDate: date(1),
              lastDate: date(lastDay),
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
                  for (var d = 1; d <= lastDay; d++)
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
          if (backend && planned.isLoading) const LinearProgressIndicator(),
          if (backend && planned.hasError)
            TextButton(
              onPressed: () => ref.invalidate(plannedMeetingsProvider),
              child: Text(l.accountRefresh),
            ),
          if (meetings.isNotEmpty) MeetingScheduleList(meetings),
          if (scheduled.isNotEmpty || meetings.isEmpty) ...[
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l.daily)),
                ButtonSegment(value: true, label: Text(l.weekly)),
              ],
              selected: {_weekly},
              onSelectionChanged: (v) => setState(() => _weekly = v.first),
            ),
            for (var d = 1; d <= lastDay; d++)
              if (_weekly || d == selected) ...[
                SectionTitle(DateFormat.MMMMEEEEd(locale).format(date(d))),
                if (!scheduled.any((c) => c.day == d)) Text(l.noClass),
                for (final c
                    in scheduled.where((c) => c.day == d).toList()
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
                                d != now.weekday
                                    ? l.scheduled
                                    : clock.compareTo(c.end) >= 0
                                    ? l.done
                                    : clock.compareTo(c.start) >= 0
                                    ? l.ongoing
                                    : l.next,
                                color:
                                    d == now.weekday &&
                                        clock.compareTo(c.start) >= 0 &&
                                        clock.compareTo(c.end) < 0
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
                                onPressed: () => lecturer
                                    ? Navigator.of(context).push<void>(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ClassDetailPage(c.classId),
                                        ),
                                      )
                                    : showDialog<void>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(c.name),
                                          content: Text(
                                            '${c.code}\n${c.lecturer}\n${c.start}–${c.end} · ${l.room} ${c.room}',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: Text(
                                                MaterialLocalizations.of(
                                                  ctx,
                                                ).closeButtonLabel,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                child: Text(l.scheduleDetail),
                              ),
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
        ],
      );
    }

    if (lecturer) {
      return ref
          .watch(lecturerProvider)
          .when(
            data: (data) => schedule(
              data.now,
              data.activeClasses
                  .expand(
                    (c) => c.schedules.isEmpty
                        ? [if (c.info.day > 0) c.info]
                        : c.schedules,
                  )
                  .toList(),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorStateView(
              error: e,
              onRetry: () => ref.invalidate(lecturerProvider),
            ),
          );
    }
    return AcademicView((data) => schedule(data.now, data.enrolled));
  }
}
