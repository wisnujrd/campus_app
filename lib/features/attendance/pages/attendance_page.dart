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
import '../../academic/repositories/meeting_repository.dart';

class AttendancePage extends ConsumerWidget {
  const AttendancePage({super.key, this.meetingId});
  final String? meetingId;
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
    final demo = ref.watch(attendanceDemoProvider);
    final realtime = demo
        ? false
        : ref.watch(attendanceEventsProvider).value?.connected ?? false;
    final data = state.value;
    if (data == null) return const Center(child: CircularProgressIndicator());
    final now = attendanceNow(ref);
    final planning = ref.watch(plannedMeetingsProvider);
    final meetings = planning.value ?? const <PlannedMeeting>[];
    final live = [
      for (final entry in data.entries)
        for (final r in entry.value)
          if (r.latest.active(now) &&
              (meetingId == null || meetingId == r.meeting.id))
            (course: entry.key, report: r),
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
              Text(
                demo ? l.attDemo : (realtime ? l.attBackend : l.attPolling),
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
                        demo &&
                        !meetings.any((m) => m.classId == entry.key.id) &&
                        !entry.value.any((r) => r.latest.active(now))) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.add),
                        label: Text(l.attOpen),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => SessionForm(entry.key, 1),
                        ),
                      ),
                    ],
                    if (teacher &&
                        (!demo ||
                            meetings.any(
                              (m) => m.classId == entry.key.id,
                            ))) ...[
                      if (planning.isLoading) const LinearProgressIndicator(),
                      if (planning.hasError)
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(plannedMeetingsProvider),
                          child: Text(l.accountRefresh),
                        ),
                      for (final meeting in meetings.where(
                        (m) =>
                            m.classId == entry.key.id &&
                            (meetingId == null || meetingId == m.id),
                      ))
                        ExpansionTile(
                          initiallyExpanded: meetingId == meeting.id,
                          title: Text(
                            '${l.attMeeting} ${meeting.number} - ${meeting.topic}',
                          ),
                          subtitle: Text(
                            '${DateFormat.yMMMd(l.localeName).format(meeting.date)} - ${meeting.start}-${meeting.end} - ${meeting.room}',
                          ),
                          children: [
                            if (meeting.description.isNotEmpty)
                              Text(meeting.description),
                            Text(
                              '${l.attPresent} - ${entry.value.where((r) => r.meeting.id == meeting.id).firstOrNull?.present.length ?? 0}/${entry.key.size}',
                            ),
                            if (!meeting.canOpen(now))
                              Text(l.attFutureMeeting)
                            else if (!entry.value.any(
                              (r) => r.latest.active(now),
                            ))
                              FilledButton(
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (_) => SessionForm(
                                    entry.key,
                                    meeting.number,
                                    fixedMeeting: true,
                                  ),
                                ),
                                child: Text(
                                  entry.value.any(
                                        (r) => r.meeting.id == meeting.id,
                                      )
                                      ? l.attReopen
                                      : l.attOpen,
                                ),
                              ),
                          ],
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
    final title =
        '${l.attMeeting} ${report.meeting.number} ${report.meeting.topic}'
            .trim();
    final status = active ? l.active : l.attEnded;
    if (teacher) {
      final remaining = (size - report.present.length).clamp(0, size);
      return ExpansionTile(
        key: PageStorageKey(report.meeting.id),
        tilePadding: EdgeInsets.zero,
        title: Text('$title · ${report.present.length}/$size'),
        subtitle: Text('$status · ${date.format(report.latest.start)}'),
        children: [
          Text(
            '${l.attPresent}: ${report.present.length} ? ${l.attNotPresent}: $remaining',
          ),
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
      await repo.attend(s.id, value, point, simulated: demo);
      if (mounted && !demo) ref.invalidate(attendanceReportsProvider);
      if (!messenger.mounted) return;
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
    final demo = ref.watch(attendanceDemoProvider);
    final qrState = widget.teacher ? attendanceQr(ref, s, widget.now) : null;
    final qr = qrState?.asData?.value;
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
          if (widget.teacher)
            Text(
              '${DateFormat.Hm(l.localeName).format(s.start)} - ${DateFormat.Hm(l.localeName).format(s.end)}',
            ),
          if (s.meeting.topic.isNotEmpty) Text(s.meeting.topic),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusChip('${l.attSession} ${countdown(widget.now, s.end)}'),
              if (qr != null || (!widget.teacher && demo))
                StatusChip(
                  '${l.attCode} ${countdown(widget.now, qr?.expiresAt ?? s.tokenEnd(widget.now))}',
                  color: AppColors.blue,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.teacher) ...[
            if (qrState?.hasError == true) Text(issueText(l, qrState?.error)),
            if (qrState?.isLoading == true) const LinearProgressIndicator(),
            if (qr != null)
              Center(
                child: QrImageView(
                  data: qr.value,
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
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() {
                        _busy = true;
                        _error = null;
                      });
                      try {
                        await repo.close(s.id);
                        if (mounted && !demo) {
                          ref.invalidate(attendanceReportsProvider);
                        }
                      } on AttendanceIssue catch (e) {
                        if (mounted) setState(() => _error = e);
                      } finally {
                        if (mounted) setState(() => _busy = false);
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
            if (demo)
              OutlinedButton(
                onPressed: () => _check(_Mode.inside),
                child: Text(l.attInside),
              ),
            if (demo)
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
