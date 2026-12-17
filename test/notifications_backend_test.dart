import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/pages/notification_page.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/features/notifications/repositories/notification_repository.dart';
import 'package:campus_app/features/notifications/repositories/supabase_notification_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _student = '00000000-0000-4000-8000-0000000000a1';
const _letter = '00000000-0000-4000-8000-0000000000b1';
const _class = '00000000-0000-4000-8000-0000000000c1';

Map<String, dynamic> _row(
  String id,
  String category,
  String event, {
  String? entity,
  Object? payload = const <String, dynamic>{},
  String created = '2026-12-16T03:00:00+00:00',
  String? readAt,
}) => {
  'id': id,
  'category': category,
  'event_key': event,
  'entity_id': entity,
  'payload': payload,
  'created_at': created,
  'read_at': readAt,
};

/// Notices shaped like rows from public.notifications.
List<CampusNotice> _serverNotices() => [
  for (final row in [
    _row(
      'n1',
      'letters',
      'letter',
      entity: _letter,
      payload: {'status': 'issued'},
    ),
    _row(
      'n2',
      'academic',
      'gradesPublished',
      entity: _class,
      payload: {'class_id': _class},
      created: '2026-12-15T02:00:00+00:00',
    ),
    // Seed rows carry no payload, so the letter status is unknown.
    _row(
      'n3',
      'letters',
      'letter',
      entity: '00000000-0000-4000-8000-0000000000b2',
      created: '2026-12-14T01:00:00+00:00',
      readAt: '2026-12-14T02:00:00+00:00',
    ),
  ])
    noticeFromRow(row, _student, UserRole.student)!,
];

class _FakeNotices implements NotificationRepository {
  _FakeNotices(this.notices);
  final List<CampusNotice> notices;
  Object? listError, markError;
  int listCalls = 0;

  /// Ids passed to mark, with null for mark all.
  final marked = <String?>[];

  @override
  Future<List<CampusNotice>> list() async {
    listCalls++;
    if (listError case final error?) throw error;
    return [...notices];
  }

  @override
  Future<int> unread() async => notices.where((n) => !n.read).length;

  @override
  Future<bool> mark(String id) async {
    if (markError case final error?) throw error;
    marked.add(id);
    final notice = notices.where((n) => n.id == id && !n.read).firstOrNull;
    notice?.read = true;
    return notice != null;
  }

  @override
  Future<void> markAll() async {
    marked.add(null);
    for (final notice in notices) {
      notice.read = true;
    }
  }
}

void main() {
  group('noticeFromRow', () {
    test('maps a server row with its status and local time', () {
      final notice = _serverNotices().first;
      expect(notice.id, 'n1');
      expect(notice.recipient, _student);
      expect(notice.kind, NoticeKind.letters);
      expect(notice.event, NoticeEvent.letter);
      expect(notice.reference, _letter);
      expect(notice.route, '/administration');
      expect(notice.detail, 'issued');
      expect(notice.read, isFalse);
      expect(notice.time, DateTime.utc(2026, 12, 16, 3).toLocal());
      expect(notice.time.isUtc, isFalse);
    });

    test('read_at marks it read; missing payload and entity stay empty', () {
      final notice = noticeFromRow(
        _row(
          'n4',
          'attendance',
          'attendanceRecorded',
          payload: null,
          readAt: '2026-12-16T04:00:00+00:00',
        ),
        _student,
        UserRole.student,
      )!;
      expect(notice.read, isTrue);
      expect(notice.detail, '');
      expect(notice.reference, '');
      expect(notice.route, '/attendance');
      expect(_serverNotices()[1].detail, '');
    });

    test('learning notices show the item title the server sends', () {
      for (final event in ['learningPublished', 'feedback']) {
        final notice = noticeFromRow(
          _row(
            'l-$event',
            'learning',
            event,
            payload: {'class_id': 'c1', 'kind': 'material', 'title': 'Modul 3'},
          ),
          _student,
          UserRole.student,
        )!;
        expect(notice.detail, 'Modul 3');
        expect(notice.route, '/elearning');
      }
    });

    test('an unknown category or event is skipped', () {
      expect(
        noticeFromRow(_row('x', 'chat', 'letter'), _student, UserRole.student),
        isNull,
      );
      expect(
        noticeFromRow(
          _row('y', 'letters', 'letterArchived'),
          _student,
          UserRole.student,
        ),
        isNull,
      );
    });

    test('routes follow the recipient role', () {
      expect(
        noticeRoute(NoticeEvent.planSubmitted, UserRole.admin),
        '/admin/plans',
      );
      expect(
        noticeRoute(NoticeEvent.planSubmitted, UserRole.student),
        '/study-plan',
      );
      expect(noticeRoute(NoticeEvent.payment, UserRole.student), '/finance');
      expect(
        noticeRoute(NoticeEvent.gradesPublished, UserRole.student),
        '/grades',
      );
      for (final event in NoticeEvent.values) {
        expect(noticeRoute(event, UserRole.student), startsWith('/'));
      }
    });
  });

  group('providers', () {
    test('the badge counts unread notices from the repository', () async {
      final fake = _FakeNotices(_serverNotices());
      final container = ProviderContainer(
        overrides: [notificationRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(unreadNoticesProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(unreadCountProvider.future);
      expect(container.read(unreadNoticesProvider), 2);
    });

    test('a failed load is not retried in the background', () async {
      final fake = _FakeNotices(_serverNotices())
        ..listError = Exception('offline');
      final container = ProviderContainer(
        overrides: [notificationRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(noticeListProvider, (_, _) {});
      addTearDown(sub.close);
      await expectLater(
        container.read(noticeListProvider.future),
        throwsA(anything),
      );
      // Riverpod's default retry would try again after 200 ms.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(fake.listCalls, 1);
    });
  });

  group('page with server notices', () {
    Future<_FakeNotices> pump(
      WidgetTester tester, {
      _FakeNotices? fake,
      Locale locale = const Locale('id'),
    }) async {
      final notices = fake ?? _FakeNotices(_serverNotices());
      final router = GoRouter(
        initialLocation: '/notifications',
        routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, _) => Scaffold(
              appBar: AppBar(actions: const [NotificationBell()]),
              body: const NotificationPage(),
            ),
          ),
          GoRoute(
            path: '/grades',
            builder: (_, state) => Scaffold(
              body: Text('grades ${state.uri.queryParameters['ref']}'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(notices),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return notices;
    }

    testWidgets('lists notices without raw references', (tester) async {
      final fake = await pump(tester);
      expect(find.text('Belum dibaca · 2'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Diterbitkan'), findsOneWidget);
      expect(find.text('Nilai akademik dipublikasikan'), findsOneWidget);
      // The seed letter has no status, so the category stands in for it.
      expect(find.text('Surat Digital'), findsOneWidget);
      expect(find.textContaining(_letter), findsNothing);
      expect(find.textContaining(_class), findsNothing);
      expect(fake.listCalls, 1);

      await tester.tap(find.byTooltip('Muat ulang'));
      await tester.pumpAndSettle();
      expect(fake.listCalls, 2);
    });

    testWidgets('marks one, then all, and updates the badge', (tester) async {
      final fake = await pump(tester);
      await tester.tap(find.byTooltip('Sudah dibaca').first);
      await tester.pumpAndSettle();
      expect(fake.marked, ['n1']);
      expect(find.text('Belum dibaca · 1'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.text('Tandai semua dibaca'));
      await tester.pumpAndSettle();
      expect(fake.marked, ['n1', null]);
      expect(find.text('Belum dibaca · 0'), findsOneWidget);
      final markAll = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Tandai semua dibaca'),
      );
      expect(markAll.onPressed, isNull);
    });

    testWidgets('opening a notice marks it and follows its route', (
      tester,
    ) async {
      final fake = await pump(tester);
      await tester.tap(find.text('Nilai akademik dipublikasikan'));
      await tester.pumpAndSettle();
      expect(fake.marked, ['n2']);
      expect(find.text('grades $_class'), findsOneWidget);
    });

    testWidgets('a failed load shows a generic message and retries', (
      tester,
    ) async {
      final fake = _FakeNotices(_serverNotices())
        ..listError = Exception('offline 10.0.0.1');
      await pump(tester, fake: fake);
      expect(find.text('Data tidak dapat dimuat.'), findsOneWidget);
      expect(find.textContaining('offline'), findsNothing);

      fake.listError = null;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Diterbitkan'), findsOneWidget);
      expect(fake.listCalls, 2);
    });

    testWidgets('a failed mark keeps the notice unread', (tester) async {
      final fake = _FakeNotices(_serverNotices())
        ..markError = Exception('timeout');
      await pump(tester, fake: fake);
      await tester.tap(find.byTooltip('Sudah dibaca').first);
      await tester.pumpAndSettle();
      expect(find.text('Tindakan gagal. Coba lagi.'), findsOneWidget);
      expect(find.text('Belum dibaca · 2'), findsOneWidget);
    });

    testWidgets('English labels', (tester) async {
      await pump(tester, locale: const Locale('en'));
      expect(find.text('Unread · 2'), findsOneWidget);
      expect(find.text('Issued'), findsOneWidget);
      expect(find.text('Digital letters'), findsOneWidget);
      expect(find.byTooltip('Refresh'), findsOneWidget);
    });
  });
}
