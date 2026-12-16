import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../administration/models/letter.dart';
import '../../administration/pages/letter_page.dart';
import '../../elearning/models/learning.dart';
import '../models/campus_notice.dart';
import '../providers/campus_services.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNoticesProvider);
    return Badge(
      label: Text('$count'),
      isLabelVisible: count > 0,
      child: const Icon(Icons.notifications_outlined),
    );
  }
}

class NotificationPage extends ConsumerStatefulWidget {
  const NotificationPage({super.key});
  @override
  ConsumerState<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends ConsumerState<NotificationPage> {
  bool? read;
  NoticeKind? kind;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profile = ref.read(currentProfileProvider)?.id;
      final db = ref.read(mockDatabaseProvider);
      final now = ref.read(campusServicesClock)();
      if (ref.read(notificationRepositoryProvider) == null || profile == null) {
        return;
      }
      for (final item in db.learningItems) {
        final deadline = item.deadline;
        if (!item.published ||
            item.kind != LearningKind.assignment ||
            deadline == null ||
            !deadline.isAfter(now) ||
            deadline.difference(now) > const Duration(days: 1)) {
          continue;
        }
        final enrollment = db
            .roster(item.classId)
            .where((e) => db.enrollmentProfile(e.id) == profile)
            .firstOrNull;
        if (enrollment == null ||
            db.submissions.any(
              (s) => s.itemId == item.id && s.enrollmentId == enrollment.id,
            )) {
          continue;
        }
        db.notify(
          profile,
          NoticeKind.learning,
          NoticeEvent.deadline,
          item.id,
          '/elearning',
          item.title,
          now,
          version: deadline.toIso8601String(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(notificationRepositoryProvider);
    if (repo == null && !ref.watch(campusServicesDemo)) {
      return const NotConnectedView();
    }
    final unread = ref.watch(unreadNoticesProvider);
    final all = repo?.list() ?? [];
    final rows = all
        .where(
          (n) =>
              (read == null || n.read == read) &&
              (kind == null || n.kind == kind),
        )
        .toList();
    final date = DateFormat.yMMMd(l.localeName);
    final time = DateFormat.Hm(l.localeName);
    final db = ref.watch(mockDatabaseProvider);
    String category(NoticeKind value) => switch (value) {
      NoticeKind.letters => l.administration,
      NoticeKind.academic => l.academic,
      NoticeKind.attendance => l.attendance,
      NoticeKind.payment => l.finance,
      NoticeKind.learning => l.elearning,
    };
    String title(CampusNotice n) => switch (n.event) {
      NoticeEvent.letter => letterStatus(
        l,
        LetterStatus.values.byName(n.detail),
      ),
      NoticeEvent.planSubmitted => l.noticePlan,
      NoticeEvent.planDecision => l.studyPlan,
      NoticeEvent.adminAnnouncement => l.learnAnnouncement,
      NoticeEvent.attendanceOpened => l.noticeSession,
      NoticeEvent.attendanceRecorded => l.noticeAttendance,
      NoticeEvent.payment => l.noticePayment,
      NoticeEvent.learningPublished => l.noticePublished,
      NoticeEvent.deadline => l.noticeDeadline,
      NoticeEvent.feedback => l.noticeFeedback,
      NoticeEvent.gradesPublished => l.noticeGrades,
    };
    String body(CampusNotice n) => switch (n.event) {
      NoticeEvent.letter => '${l.administration} · ${n.reference}',
      NoticeEvent.planDecision =>
        '${switch (n.detail) {
          'approved' => l.approved,
          'rejected' => l.rejected,
          _ => l.revision,
        }} · ${n.reference}',
      NoticeEvent.payment =>
        '${switch (n.detail) {
          'success' => l.paySuccess,
          'failed' => l.payFailed,
          'expired' => l.payExpired,
          _ => l.payCancelled,
        }} · ${n.reference}',
      _ => n.detail,
    };
    bool available(CampusNotice n) => switch (n.kind) {
      NoticeKind.letters => db.letters.any((r) => r.id == n.reference),
      NoticeKind.payment => db.payments.any((r) => r.id == n.reference),
      NoticeKind.learning =>
        db.learningItems.any((r) => r.id == n.reference && r.published) &&
            db
                .classRecipients(
                  db.learningItems
                      .firstWhere((r) => r.id == n.reference)
                      .classId,
                )
                .contains(n.recipient),
      NoticeKind.attendance => db.attendanceSessions.any(
        (r) => r.id == n.reference,
      ),
      NoticeKind.academic => switch (n.event) {
        NoticeEvent.planSubmitted || NoticeEvent.planDecision =>
          db.studyPlans.any((r) => r.id == n.reference),
        NoticeEvent.adminAnnouncement => db.adminAnnouncements.any(
          (r) => r.id == n.reference,
        ),
        _ => db.classes.any((r) => r.id == n.reference),
      },
    };
    return CampusPage(
      title: l.notifications,
      subtitle: '${l.noticeUnread} · $unread',
      children: [
        Wrap(
          spacing: 12,
          children: [
            TextButton(
              onPressed: unread == 0
                  ? null
                  : () {
                      repo?.markAll();
                      setState(() {});
                    },
              child: Text(l.noticeMarkAll),
            ),
            DropdownButton<bool?>(
              value: read,
              onChanged: (v) => setState(() => read = v),
              items: [
                DropdownMenuItem(value: null, child: Text(l.noticeAll)),
                DropdownMenuItem(value: false, child: Text(l.noticeUnread)),
                DropdownMenuItem(value: true, child: Text(l.noticeRead)),
              ],
            ),
            DropdownButton<NoticeKind?>(
              value: kind,
              onChanged: (v) => setState(() => kind = v),
              items: [
                DropdownMenuItem(value: null, child: Text(l.noticeAll)),
                for (final value in NoticeKind.values)
                  DropdownMenuItem(value: value, child: Text(category(value))),
              ],
            ),
          ],
        ),
        if (rows.isEmpty) AppCard(child: Text(l.noticeEmpty)),
        for (var i = 0; i < rows.length; i++) ...[
          if (i == 0 || !DateUtils.isSameDay(rows[i - 1].time, rows[i].time))
            SectionTitle(date.format(rows[i].time)),
          AppCard(
            color: rows[i].read
                ? null
                : Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(switch (rows[i].kind) {
                NoticeKind.letters => Icons.description_outlined,
                NoticeKind.academic => Icons.school_outlined,
                NoticeKind.attendance => Icons.qr_code_scanner,
                NoticeKind.payment => Icons.receipt_long,
                NoticeKind.learning => Icons.menu_book_outlined,
              }),
              title: Text(title(rows[i])),
              subtitle: Text('${body(rows[i])} · ${time.format(rows[i].time)}'),
              trailing: IconButton(
                tooltip: l.noticeRead,
                icon: Icon(
                  rows[i].read
                      ? Icons.drafts_outlined
                      : Icons.mark_email_read_outlined,
                ),
                onPressed: rows[i].read
                    ? null
                    : () {
                        repo?.mark(rows[i].id);
                        setState(() {});
                      },
              ),
              onTap: () {
                final n = rows[i];
                repo?.mark(n.id);
                if (!available(n)) {
                  setState(() {});
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l.noticeMissing)));
                  return;
                }
                if (n.event == NoticeEvent.adminAnnouncement) {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(l.learnAnnouncement),
                      content: Text(n.detail),
                    ),
                  );
                  return;
                }
                context.go(
                  Uri(
                    path: n.route,
                    queryParameters: {'ref': n.reference},
                  ).toString(),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
