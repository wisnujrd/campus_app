import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/errors/error_cause.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../models/attendance.dart';
import '../providers/attendance_providers.dart';
import '../services/attendance_services.dart';
import 'attendance_messages.dart';
import 'projector_page.dart';
import 'scanner_page.dart';
import 'session_form.dart';

class AttendancePage extends ConsumerWidget {
  const AttendancePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final teacher = ref.watch(sessionProvider) == UserRole.lecturer;
    final state = ref.watch(attendanceReportsProvider);
    if (state.hasError) {
      if (causedBy<FeatureUnavailable>(state.error!)) {
        return const NotConnectedView();
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.attUnavailable, textAlign: TextAlign.center),
            TextButton(
              onPressed: () => ref.invalidate(attendanceReportsProvider),
              child: Text(l.attRetry),
            ),
          ],
        ),
      );
    }
    final data = state.asData?.value;
    if (data == null) return const Center(child: CircularProgressIndicator());
    final now = ref.watch(attendanceClockProvider)();
    final live = [
      for (final entry in data.entries)
        for (final r in entry.value)
          if (r.latest.active(now)) (course: entry.key, report: r),
    ];
    if (live.isNotEmpty) ref.watch(attendanceTickProvider);
    final count = data.values.expand((v) => v).length;
    final attended = data.values
        .expand((v) => v)
        .where((r) => r.present.isNotEmpty)
        .length;
    return CampusPage(
      title: l.attendance,
      subtitle: teacher ? l.attRecap : l.attHistory,
      trailing: const Icon(
        Icons.qr_code_scanner_rounded,
        color: Colors.white,
        size: 30,
      ),
      overlap: true,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                teacher
                    ? '${l.classes} · ${data.length}'
                    : '${l.attPresent} · $attended / $count',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (!teacher && count > 0) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: attended / count, minHeight: 7),
                Text('${(attended * 100 / count).round()}%'),
              ],
              const SizedBox(height: 8),
              Text(l.attDemo, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        SectionTitle(l.attLive),
        if (live.isEmpty) AppCard(child: Text(l.attEmpty)),
        CardGrid(
          maxColumns: 2,
          minWidth: 320,
          children: [
            for (final item in live)
              _LiveCard(
                key: ValueKey(item.report.latest.id),
                course: item.course,
                report: item.report,
                teacher: teacher,
                now: now,
              ),
          ],
        ),
        SectionTitle(teacher ? l.attRecap : l.attHistory),
        if (data.isEmpty) Text(l.noClass),
        CardGrid(
          maxColumns: 2,
          minWidth: 320,
          children: [
            for (final entry in data.entries)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      entry.key.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (teacher) Text('${l.studentList} · ${entry.key.size}'),
                    if (entry.value.isNotEmpty)
                      Text(
                        '${l.attPresent} · ${entry.value.expand((r) => r.present).length} / ${entry.value.length * (teacher ? entry.key.size : 1)}',
                      ),
                    if (teacher &&
                        !entry.value.any((r) => r.latest.active(now))) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.add),
                        label: Text(l.attOpen),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => SessionForm(
                            entry.key,
                            entry.value.isEmpty
                                ? 1
                                : (entry.value.first.meeting.number % 16) + 1,
                          ),
                        ),
                      ),
                    ],
                    if (entry.value.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(l.attNoHistory),
                      ),
                    for (final r in entry.value) ...[
                      const Divider(height: 24),
                      _Report(
                        report: r,
                        teacher: teacher,
                        now: now,
                        size: entry.key.size,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({
    required this.report,
    required this.teacher,
    required this.now,
    required this.size,
  });
  final MeetingReport report;
  final bool teacher;
  final DateTime now;
  final int size;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final date = DateFormat.yMMMd(l.localeName).add_Hm();
    final active = report.latest.active(now);
    final title = '${l.attMeeting} ${report.meeting.number}';
    final status = active ? l.active : l.attEnded;
    if (teacher) {
      return ExpansionTile(
        key: PageStorageKey(report.meeting.id),
        tilePadding: EdgeInsets.zero,
        title: Text('$title · ${report.present.length}/$size'),
        subtitle: Text('$status · ${date.format(report.latest.start)}'),
        children: [
          if (report.present.isEmpty) Text(l.attNone),
          for (final p in report.present)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name),
              subtitle: Text(
                '${p.nim} · ${date.format(p.record.time)}\n${p.record.simulated ? l.attDemoMode : l.attDeviceMode}',
              ),
            ),
        ],
      );
    }
    final record = report.present.firstOrNull?.record;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(title),
            StatusChip(
              record == null ? l.attNone : l.attPresent,
              color: record == null ? AppColors.muted : AppColors.success,
            ),
          ],
        ),
        Text(
          record == null
              ? '$status · ${date.format(report.latest.start)}'
              : '${date.format(record.time)} · ${record.simulated ? l.attDemoMode : l.attDeviceMode}',
        ),
      ],
    );
  }
}

enum _Mode { device, inside, outside }

class _LiveCard extends ConsumerStatefulWidget {
  const _LiveCard({
    super.key,
    required this.course,
    required this.report,
    required this.teacher,
    required this.now,
  });
  final AttendanceClass course;
  final MeetingReport report;
  final bool teacher;
  final DateTime now;
  @override
  ConsumerState<_LiveCard> createState() => _LiveCardState();
}

class _LiveCardState extends ConsumerState<_LiveCard> {
  bool _busy = false;
  AttendanceIssue? _error;

  Future<void> _check(_Mode mode) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = widget.report.latest;
    final repo = ref.read(attendanceRepositoryProvider);
    final demo = mode != _Mode.device;
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    try {
      final value = demo
          ? repo.simulateScan(s.id)
          : await Navigator.of(context).push<String>(
              MaterialPageRoute(builder: (_) => const ScannerPage()),
            );
      if (value == null) return;
      if (!mounted) {
        if (messenger.mounted) {
          messenger.showSnackBar(SnackBar(content: Text(l.attExpired)));
        }
        return;
      }
      final location = demo
          ? DemoLocation(s.center, outside: mode == _Mode.outside)
          : ref.read(deviceLocationProvider);
      final point = await location.locate();
      if (!mounted) {
        if (messenger.mounted) {
          messenger.showSnackBar(SnackBar(content: Text(l.attExpired)));
        }
        return;
      }
      if (repo != ref.read(attendanceRepositoryProvider)) return;
      repo.attend(s.id, value, point, simulated: demo);
      messenger.showSnackBar(SnackBar(content: Text(l.attSuccess)));
    } on AttendanceIssue catch (e) {
      if (mounted) {
        setState(() => _error = e);
      } else if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(issueText(l, e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.report.latest;
    final l = AppLocalizations.of(context);
    final repo = ref.watch(attendanceRepositoryProvider);
    final present = widget.report.present;
    String? qr;
    if (widget.teacher) {
      try {
        qr = repo.displayToken(s.id);
      } on AttendanceIssue catch (e) {
        return AppCard(child: Text(issueText(l, e)));
      }
    }
    return AppCard(
      borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: .35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.course.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text('${l.attMeeting} ${s.meeting.number} · ${s.radius} m'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusChip('${l.attSession} ${countdown(widget.now, s.end)}'),
              StatusChip(
                '${l.attCode} ${countdown(widget.now, s.tokenEnd(widget.now))}',
                color: AppColors.blue,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.teacher) ...[
            Center(
              child: QrImageView(
                data: qr!,
                size: 220,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.all(18),
                semanticsLabel: l.scanQr,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.fullscreen),
              label: Text(l.attProject),
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) =>
                      ProjectorPage(course: widget.course, session: s),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${l.attPresent} · ${present.length}/${widget.course.size}',
              textAlign: TextAlign.center,
            ),
            for (final p in present) Text('${p.name} · ${p.nim}'),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                try {
                  repo.close(s.id);
                } on AttendanceIssue catch (e) {
                  setState(() => _error = e);
                }
              },
              child: Text(l.attClose),
            ),
          ] else if (present.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.check_circle, color: AppColors.success),
                const SizedBox(width: 8),
                Expanded(child: Text(l.attSuccess)),
              ],
            )
          else if (_busy) ...[
            const LinearProgressIndicator(),
            Text(l.attWaiting),
          ] else ...[
            FilledButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l.attDevice),
              onPressed: () => _check(_Mode.device),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _check(_Mode.inside),
              child: Text(l.attInside),
            ),
            OutlinedButton(
              onPressed: () => _check(_Mode.outside),
              child: Text(l.attOutside),
            ),
          ],
          if (_error != null)
            Text(
              issueText(l, _error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
  }
}
