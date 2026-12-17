import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../models/attendance.dart';
import '../providers/attendance_providers.dart';
import 'attendance_messages.dart';

String countdown(DateTime now, DateTime end) {
  final seconds = math.max(
    0,
    (end.difference(now).inMilliseconds / 1000).ceil(),
  );
  return '${(seconds ~/ 60).toString().padLeft(2, "0")}:${(seconds % 60).toString().padLeft(2, "0")}';
}

/// Only the QR and class metadata belong on the shared projection surface.
class ProjectorPage extends ConsumerWidget {
  const ProjectorPage({super.key, required this.course, required this.session});
  final AttendanceClass course;
  final AttendanceSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    void exit() => Navigator.of(context).maybePop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): exit},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: AppColors.ink,
          body: SafeArea(
            child: Column(
              children: [
                ColoredBox(
                  color: AppColors.blue,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            course.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: MediaQuery.sizeOf(context).width >= 800
                                  ? 32
                                  : 20,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l.attExitProject,
                          onPressed: exit,
                          icon: const Icon(
                            Icons.fullscreen_exit,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: _body(context, ref, l)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, AppLocalizations l) {
    Widget message(String text) => Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 30),
      ),
    );
    if (ref.watch(sessionProvider) != UserRole.lecturer) {
      return message(l.unauthorized);
    }
    final reports = ref.watch(attendanceReportsProvider);
    if (reports.hasError) return message(l.attUnavailable);
    final data = reports.value;
    if (data == null) return const Center(child: CircularProgressIndicator());
    final current = data.values
        .expand((list) => list)
        .map((r) => r.latest)
        .where((s) => s.id == session.id)
        .firstOrNull;
    if (current == null || current.closed) return message(l.attClosed);
    final now = attendanceNow(ref);
    if (!current.active(now)) return message(l.attExpired);
    ref.watch(attendanceTickProvider);
    final status = attendanceQr(ref, current, now);
    if (status.hasError) return message(issueText(l, status.error));
    final code = status.asData?.value;
    final demo = ref.watch(attendanceDemoProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 640 && box.maxWidth > box.maxHeight;
        final side = wide
            ? math.min(box.maxHeight - 24, box.maxWidth * .62)
            : math.min(box.maxWidth - 32, box.maxHeight * .62);
        final qr = code == null
            ? const CircularProgressIndicator()
            : QrImageView(
                key: ValueKey(current.slot(now)),
                data: code.value,
                size: math.max(140.0, side),
                backgroundColor: Colors.white,
                padding: EdgeInsets.all(math.max(16.0, side * .1)),
                semanticsLabel: l.scanQr,
              );
        final scale = (box.maxWidth / 1280).clamp(.64, 1.65);
        Widget timer(String label, DateTime end) => Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24 * scale, color: Colors.white),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                countdown(now, end),
                style: TextStyle(
                  fontSize: 72 * scale,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        );
        final details = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${demo ? l.attDemoMode : l.attDeviceMode} · ${l.attMeeting} ${current.meeting.number}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.lightBlueAccent.shade100,
                fontSize: 22 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            timer(l.attCode, code?.expiresAt ?? now),
            const Divider(color: Colors.white24, height: 24),
            timer(l.attSession, current.end),
          ],
        );
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: wide
                ? Row(
                    children: [
                      qr,
                      const SizedBox(width: 24),
                      Expanded(child: details),
                    ],
                  )
                : Column(children: [qr, const SizedBox(height: 12), details]),
          ),
        );
      },
    );
  }
}
