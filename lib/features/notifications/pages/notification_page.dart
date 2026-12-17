import 'package:flutter/material.dart';
import '../../classes/pages/assignment_list.dart';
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
import '../repositories/notification_repository.dart';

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
      final repo = ref.read(notificationRepositoryProvider);
      if (repo == null) return;
      if (repo is! MockNotificationRepository) {
        // Without Realtime the badge is only as fresh as the last load.
        ref.invalidate(unreadCountProvider);
        return;
      }
      final profile = ref.read(currentProfileProvider)?.id;
      final db = ref.read(mockDatabaseProvider);
      final now = ref.read(campusServicesClock)();
      if (profile == null) return;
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

  void _reload() {
    ref.invalidate(noticeListProvider);
    ref.invalidate(unreadCountProvider);
  }

  /// Runs a mark action, reporting a failure without its details.
  Future<void> _act(
    Future<Object?> Function(NotificationRepository) run,
  ) async {
    final repo = ref.read(notificationRepositoryProvider);
    if (repo == null) return;
    try {
      await run(repo);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).actionFailed)),
        );
      }
    }
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(notificationRepositoryProvider);
    if (repo == null && !ref.watch(campusServicesDemo)) {
      return const NotConnectedView();
    }
    // Demo notices point into the demo store, which can be checked here.
    final demo = repo is MockNotificationRepository;
    final notices = ref.watch(noticeListProvider);
    if (notices.hasError && !notices.hasValue) {
      return ErrorStateView(error: notices.error!, onRetry: _reload);
    }
    final all = notices.value;
    if (all == null) return const LoadingView();
    final unread = ref.watch(unreadNoticesProvider);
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
    // Server rows carry UUID references, which mean nothing to a reader.
    String withRef(String text, CampusNotice n) =>
        demo ? '$text · ${n.reference}' : text;
    String title(CampusNotice n) => switch (n.event) {
      NoticeEvent.letter => switch (LetterStatus.values.asNameMap()[n.detail]) {
        final status? => letterStatus(l, status),
        null => l.administration,
      },
      NoticeEvent.planSubmitted => l.noticePlan,
      NoticeEvent.planDecision => l.studyPlan,
      NoticeEvent.lecturerAssignment => l.assignmentTitle,
      NoticeEvent.adminAnnouncement => l.learnAnnouncement,
      NoticeEvent.attendanceOpened => l.noticeSession,
      NoticeEvent.attendanceRecorded => l.noticeAttendance,
      NoticeEvent.payment => l.noticePayment,
      NoticeEvent.learningPublished => l.noticePublished,
      NoticeEvent.learningAssignment => l.learnTask,
      NoticeEvent.learningAnnouncement => l.learnAnnouncement,
      NoticeEvent.deadline => l.noticeDeadline,
      NoticeEvent.feedback => l.noticeFeedback,
      NoticeEvent.gradesPublished => l.noticeGrades,
    };
    String body(CampusNotice n) => switch (n.event) {
      NoticeEvent.lecturerAssignment => assignmentStatus(l, n.detail),
      NoticeEvent.letter => withRef(l.administration, n),
      NoticeEvent.planDecision => withRef(switch (n.detail) {
        'approved' => l.approved,
        'rejected' => l.rejected,
        _ => l.revision,
      }, n),
      NoticeEvent.payment => withRef(switch (n.detail) {
        'success' => l.paySuccess,
        'failed' => l.payFailed,
        'expired' => l.payExpired,
        _ => l.payCancelled,
      }, n),
      _ => n.detail,
    };
    // Only the demo store can be checked here. A backend target that is
    // gone or not connected yet says so on its own page.
    bool available(CampusNotice n) =>
        !demo ||
        switch (n.kind) {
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
      trailing: IconButton(
        tooltip: l.refresh,
        color: Colors.white,
        icon: const Icon(Icons.refresh),
        onPressed: _reload,
      ),
      children: [
        Wrap(
          spacing: 12,
          children: [
            TextButton(
              onPressed: unread == 0
                  ? null
                  : () => _act((repo) => repo.markAll()),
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
              subtitle: Text(
                [
                  body(rows[i]),
                  time.format(rows[i].time),
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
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
                        final id = rows[i].id;
                        _act((repo) => repo.mark(id));
                      },
              ),
              onTap: () async {
                final n = rows[i];
                if (!n.read) await _act((repo) => repo.mark(n.id));
                if (!context.mounted) return;
                if (!available(n)) {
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
                  Uri.parse(n.route)
                      .replace(
                        queryParameters: {
                          ...Uri.parse(n.route).queryParameters,
                          'ref': n.reference,
                        },
                      )
                      .toString(),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
