import 'package:campus_app/features/administration/models/letter.dart';
import 'package:campus_app/features/administration/pages/letter_page.dart';
import 'package:campus_app/features/administration/repositories/letter_repository.dart';
import 'package:campus_app/features/administration/repositories/supabase_letter_repository.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _student = '00000000-0000-4000-8000-0000000000a1';
const _letter = '00000000-0000-4000-8000-00007f3c2a10';

Map<String, dynamic> _row({
  String id = _letter,
  String type = 'active',
  String status = 'revision',
  Object? history,
}) => {
  'id': id,
  'student_id': _student,
  'type_code': type,
  'purpose': 'Beasiswa',
  'extra': 'Kantor beasiswa',
  'status': status,
  'identity_snapshot': {
    'full_name': 'Budi',
    'nim': 'NIM-1',
    'program': 'Teknik Informatika',
  },
  'created_at': '2026-12-16T01:00:00+00:00',
  'updated_at': '2026-12-16T03:00:00+00:00',
  'letter_status_history':
      history ??
      [
        // Out of order on purpose; draft and submitted share one instant.
        {
          'status': 'revision',
          'note': 'Lengkapi',
          'changed_at': '2026-12-16T03:00:00+00:00',
        },
        {
          'status': 'submitted',
          'note': '',
          'changed_at': '2026-12-16T01:00:00+00:00',
        },
        {
          'status': 'draft',
          'note': '',
          'changed_at': '2026-12-16T01:00:00+00:00',
        },
      ],
};

class _Account implements AuthRepository {
  _Account(this.role);
  final UserRole role;

  @override
  Future<AuthAccount> signIn(String email, String password) async => (
    profileId: _student,
    role: role,
    profile: const Profile(_student, 'Budi', 'budi@x.test'),
  );

  @override
  Future<AuthAccount?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

/// Server-shaped requests, without attachments.
class _FakeLetters implements LetterRepository {
  _FakeLetters(this.rows);
  final List<LetterRequest> rows;
  Object? listError, saveError;
  int listCalls = 0;
  final saved = <({String purpose, String? id, bool submit})>[];
  final moved = <(String, LetterStatus, String)>[];

  @override
  bool get attachments => false;

  @override
  Future<String> studentNumber() async => 'NIM-1';

  @override
  Future<List<LetterRequest>> list() async {
    listCalls++;
    if (listError case final error?) throw error;
    return [...rows];
  }

  @override
  Future<LetterRequest> save(
    LetterType type,
    String purpose,
    String extra,
    ({String name, int size})? file, {
    String? id,
    bool submit = false,
    LearningAttachment? upload,
  }) async {
    if (saveError case final error?) throw error;
    saved.add((purpose: purpose, id: id, submit: submit));
    final now = DateTime(2026, 12, 16, 9);
    final request = LetterRequest(
      '9a8b7c6d-0000-4000-8000-0000000000c1',
      _student,
      'Budi',
      'NIM-1',
      'Teknik Informatika',
      type,
      purpose,
      extra,
      null,
      [
        (status: LetterStatus.draft, time: now, note: ''),
        if (submit) (status: LetterStatus.submitted, time: now, note: ''),
      ],
    );
    rows.insert(0, request);
    return request;
  }

  @override
  Future<void> transition(
    String id,
    LetterStatus target, {
    String note = '',
    LearningAttachment? upload,
  }) async => moved.add((id, target, note));

  @override
  Future<String?> fileUrl(String attachmentId) async => null;

  @override
  Future<String> document(String id) async => 'SIM/$id';
}

void main() {
  group('letterFromRow', () {
    test('maps identity, history order and local times', () {
      final letter = letterFromRow(_row())!;
      expect(letter.id, _letter);
      expect(letter.studentId, _student);
      expect(letter.name, 'Budi');
      expect(letter.nim, 'NIM-1');
      expect(letter.program, 'Teknik Informatika');
      expect(letter.type, LetterType.active);
      expect(letter.attachment, isNull);
      expect(letter.steps.map((s) => s.status), [
        LetterStatus.draft,
        LetterStatus.submitted,
        LetterStatus.revision,
      ]);
      expect(letter.status, LetterStatus.revision);
      expect(letter.steps.last.note, 'Lengkapi');
      expect(letter.steps.first.time, DateTime.utc(2026, 12, 16, 1).toLocal());
    });

    test('the status column wins when history is missing or behind', () {
      final bare = letterFromRow(_row(status: 'submitted', history: []))!;
      expect(bare.steps.single.status, LetterStatus.submitted);
      expect(bare.steps.single.time, DateTime.utc(2026, 12, 16, 3).toLocal());
      final behind = letterFromRow(
        _row(
          status: 'review',
          history: [
            {
              'status': 'submitted',
              'note': '',
              'changed_at': '2026-12-16T01:00:00+00:00',
            },
            {
              'status': 'archived',
              'note': '',
              'changed_at': '2026-12-16T02:00:00+00:00',
            },
          ],
        ),
      )!;
      expect(behind.steps.map((s) => s.status), [
        LetterStatus.submitted,
        LetterStatus.review,
      ]);
    });

    test('an unknown type or status is skipped', () {
      expect(letterFromRow(_row(type: 'transcript')), isNull);
      expect(letterFromRow(_row(status: 'archived')), isNull);
    });
  });

  test('server refusals become letter issues', () {
    PostgrestException refusal(String code) =>
        PostgrestException(message: 'x', code: code);
    expect(letterIssueOf(refusal('42501')), LetterIssue.access);
    expect(letterIssueOf(refusal('22023')), LetterIssue.invalid);
    expect(letterIssueOf(refusal('23514')), LetterIssue.transition);
    expect(letterIssueOf(refusal('08006')), isNull);
  });

  test('server ids are shortened for reading', () {
    expect(letterReference(_letter), '7F3C2A10');
    // Seed ids share their head, so the head would not tell them apart.
    expect(
      letterReference('00000000-0000-4000-8000-000000000071'),
      isNot(letterReference('00000000-0000-4000-8000-000000000072')),
    );
    expect(letterReference('REQ-1'), 'REQ-1');
  });

  group('SupabaseLetterRepository refuses before calling the server', () {
    late SupabaseClient client;
    setUp(() {
      // Nothing listens here: every case below must fail without a request.
      client = SupabaseClient(
        'http://127.0.0.1:9',
        'test-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
    });
    tearDown(() => client.dispose());

    test('invalid text, attachments, roles and missing notes', () async {
      final student = SupabaseLetterRepository(
        client,
        _student,
        UserRole.student,
      );
      expect(student.attachments, isTrue);
      await expectLater(
        student.save(LetterType.active, ' ', 'Kantor', null),
        throwsA(LetterIssue.invalid),
      );
      await expectLater(
        student.save(LetterType.active, 'x' * 501, 'Kantor', null),
        throwsA(LetterIssue.invalid),
      );
      await expectLater(
        student.save(LetterType.active, 'Beasiswa', 'Kantor', (
          name: 'a.pdf',
          size: 1,
        )),
        throwsA(LetterIssue.invalid),
      );
      final admin = SupabaseLetterRepository(client, 'admin', UserRole.admin);
      await expectLater(
        admin.save(LetterType.active, 'Beasiswa', 'Kantor', null),
        throwsA(LetterIssue.access),
      );
      await expectLater(
        admin.transition(_letter, LetterStatus.rejected, note: ' '),
        throwsA(LetterIssue.invalid),
      );
      final lecturer = SupabaseLetterRepository(
        client,
        'lecturer',
        UserRole.lecturer,
      );
      expect(await lecturer.list(), isEmpty);
    });
  });

  group('page with server letters', () {
    Future<_FakeLetters> pump(
      WidgetTester tester, {
      UserRole role = UserRole.student,
      _FakeLetters? fake,
    }) async {
      final letters = fake ?? _FakeLetters([letterFromRow(_row())!]);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_Account(role)),
          letterRepositoryProvider.overrideWithValue(letters),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).signIn('e', 'p');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LetterPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return letters;
    }

    testWidgets('lists requests with short references', (tester) async {
      await pump(tester);
      expect(find.text('Perlu revisi'), findsOneWidget);
      expect(find.textContaining('7F3C2A10'), findsOneWidget);
      expect(find.textContaining(_letter), findsNothing);
    });

    testWidgets('a student submits a new request without attachments', (
      tester,
    ) async {
      final fake = await pump(tester);
      // The service card comes before the history row of the same type.
      await tester.tap(find.text('Surat Keterangan Aktif Kuliah').first);
      await tester.pumpAndSettle();
      expect(find.text('Budi · NIM-1'), findsOneWidget);
      expect(find.text('Pilih lampiran'), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(0), 'Beasiswa');
      await tester.enterText(find.byType(TextFormField).at(1), 'Kantor');
      await tester.tap(find.text('Ajukan surat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajukan surat').last);
      await tester.pumpAndSettle();
      expect(fake.saved.single, (purpose: 'Beasiswa', id: null, submit: true));
      expect(find.text('Tersimpan'), findsOneWidget);
      expect(find.text('Diajukan'), findsWidgets);
      expect(fake.listCalls, 2);
    });

    testWidgets('a refused change says so and reloads the list', (
      tester,
    ) async {
      final fake = _FakeLetters([letterFromRow(_row())!])
        ..saveError = LetterIssue.transition;
      await pump(tester, fake: fake);
      // The service card comes before the history row of the same type.
      await tester.tap(find.text('Surat Keterangan Aktif Kuliah').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Beasiswa');
      await tester.enterText(find.byType(TextFormField).at(1), 'Kantor');
      await tester.tap(find.text('Draf'));
      await tester.pumpAndSettle();
      expect(
        find.text('Periksa isian, izin atau status pengajuan.'),
        findsOneWidget,
      );
      expect(fake.listCalls, 2);
    });

    testWidgets('an admin asks for a revision with a note', (tester) async {
      final submitted = letterFromRow(
        _row(
          status: 'submitted',
          history: [
            {
              'status': 'submitted',
              'note': '',
              'changed_at': '2026-12-16T01:00:00+00:00',
            },
          ],
        ),
      )!;
      final fake = await pump(
        tester,
        role: UserRole.admin,
        fake: _FakeLetters([submitted]),
      );
      expect(find.text('Surat Keterangan Aktif Kuliah'), findsOneWidget);
      await tester.tap(find.textContaining('7F3C2A10').first);
      await tester.pumpAndSettle();
      final review = find.widgetWithText(OutlinedButton, 'Diperiksa');
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(fake.moved.single, (_letter, LetterStatus.review, ''));
    });

    testWidgets('a failed load shows a generic message and retries', (
      tester,
    ) async {
      final fake = _FakeLetters([letterFromRow(_row())!])
        ..listError = Exception('timeout 10.0.0.1');
      await pump(tester, fake: fake);
      expect(find.text('Data tidak dapat dimuat.'), findsOneWidget);
      expect(find.textContaining('timeout'), findsNothing);
      fake.listError = null;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Perlu revisi'), findsOneWidget);
    });
  });
}
