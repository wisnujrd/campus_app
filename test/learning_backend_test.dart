import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_app/core/errors/error_cause.dart';
import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/core/errors/feature_unavailable.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/elearning/pages/elearning_page.dart';
import 'package:campus_app/features/elearning/providers/learning_providers.dart';
import 'package:campus_app/features/elearning/repositories/learning_repository.dart';
import 'package:campus_app/features/elearning/repositories/supabase_learning_repository.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/features/elearning/services/supabase_learning_storage.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/entities.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/shared/widgets/app_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _class = '00000000-0000-4000-8000-0000000000c1';
const _other = '00000000-0000-4000-8000-0000000000c2';
const _student = '00000000-0000-4000-8000-0000000000a1';
const _lecturer = '00000000-0000-4000-8000-0000000000d1';
const _uuid =
    r'[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}';
final _now = DateTime(2026, 12, 17, 9);

const LearningClass _course = (
  id: _class,
  title: 'Pemrograman Mobile',
  code: 'IF501',
  lecturer: 'Dosen Satu',
  credits: 3,
  section: 'A',
);

final _material = LearningItem(
  id: 'mat-1',
  classId: _class,
  kind: LearningKind.material,
  meeting: 1,
  title: 'Materi Pengantar',
  body: 'Baca modul pertama.',
  updated: _now.subtract(const Duration(days: 1)),
  format: MaterialKind.document,
  attachment: const LearningAttachment(
    'Modul 1.pdf',
    2048,
    id: 'file-1',
    bucket: 'campus-materials',
    path: '$_class/11111111-1111-4111-8111-111111111111.pdf',
  ),
);

final _task = LearningItem(
  id: 'task-1',
  classId: _class,
  kind: LearningKind.assignment,
  meeting: 2,
  title: 'Tugas Rancangan',
  body: 'Unggah rancangan layar.',
  updated: _now.subtract(const Duration(days: 1)),
  deadline: _now.add(const Duration(days: 3)),
);

Submission _handIn({double? score, String? feedback}) => Submission(
  'task-1',
  'enr-1',
  const LearningAttachment(
    'Jawaban.pdf',
    1024,
    id: 'file-2',
    bucket: 'campus-submissions',
    path: '$_class/$_student/22222222-2222-4222-8222-222222222222.pdf',
  ),
  _now.subtract(const Duration(hours: 2)),
  score: score,
  feedback: feedback,
);

final _storage = SupabaseLearningStorage(
  SupabaseClient(
    'http://127.0.0.1:9',
    'test-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  ),
);

/// A server-shaped repository: real file rules, no network.
class _FakeLearning implements LearningRepository {
  _FakeLearning({required this.teacher, required this.current});
  @override
  final bool teacher;
  LearningBoard current;
  Object? loadError, actionError;
  List<SubmissionRow> rows = const [];
  final saved = <LearningItem>[];
  final submitted = <LearningAttachment>[];
  final graded = <(String, double, String)>[];
  final removed = <String>[];
  var loads = 0;

  @override
  LearningStorage get storage => _storage;
  @override
  bool get simulated => false;
  @override
  DateTime now() => _now;

  LearningBoard _with({
    List<LearningItem>? items,
    Map<String, List<Submission>>? submissions,
    Set<String>? studied,
  }) => LearningBoard(
    classes: current.classes,
    items: items ?? current.items,
    studied: studied ?? current.studied,
    submissions: submissions ?? current.submissions,
    rosterSizes: current.rosterSizes,
  );

  @override
  Future<LearningBoard> board() async {
    loads++;
    if (loadError case final error?) throw error;
    return current;
  }

  @override
  Future<List<SubmissionRow>> roster(LearningItem item) async => rows;

  @override
  Future<void> mark(LearningItem item) async {
    current = _with(studied: {...current.studied, item.id});
  }

  @override
  Future<LearningItem> save(LearningItem item) async {
    if (actionError case final error?) throw error;
    saved.add(item);
    final file = item.attachment;
    final stored = LearningItem(
      id: 'new-${saved.length}',
      classId: item.classId,
      kind: item.kind,
      meeting: item.meeting,
      title: item.title.trim(),
      body: item.body.trim(),
      updated: _now,
      published: item.published,
      format: item.format,
      attachment: file == null
          ? null
          : LearningAttachment(
              file.name,
              file.size,
              id: 'file-new',
              bucket: 'campus-materials',
              path: '$_class/33333333-3333-4333-8333-333333333333.pdf',
            ),
      deadline: item.deadline,
      maximum: item.maximum,
    );
    current = _with(items: [...current.items, stored]);
    return stored;
  }

  @override
  Future<void> remove(LearningItem item) async {
    if (actionError case final error?) throw error;
    removed.add(item.id);
    current = _with(items: [...current.items.where((i) => i.id != item.id)]);
  }

  @override
  Future<void> submit(LearningItem item, LearningAttachment file) async {
    if (actionError case final error?) throw error;
    submitted.add(file);
    current = _with(
      submissions: {
        item.id: [
          Submission(
            item.id,
            'enr-1',
            LearningAttachment(file.name, file.size, id: 'file-sub'),
            _now,
          ),
        ],
      },
    );
  }

  @override
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  ) async {
    graded.add((enrollment, value, feedback));
    rows = [
      for (final row in rows)
        row.id == enrollment
            ? (
                id: row.id,
                name: row.name,
                submission: _handIn(score: value, feedback: feedback),
              )
            : row,
    ];
  }

  @override
  Future<Uri?> download(LearningAttachment file) async => Uri.parse(
    'http://127.0.0.1:54321/storage/v1/object/sign/${file.bucket}/${file.path}'
    '?token=t&download=${Uri.encodeQueryComponent(file.name)}',
  );
}

/// A signed-in role without an Auth session behind it.
class _FixedSession extends SessionNotifier {
  _FixedSession(this.role);
  final UserRole role;
  @override
  UserRole? build() => role;
}

class _Account implements AuthRepository {
  _Account(this.role);
  final UserRole role;
  @override
  Future<AuthAccount> signIn(String email, String password) async => (
    profileId: role == UserRole.lecturer ? _lecturer : _student,
    role: role,
    profile: Profile(
      role == UserRole.lecturer ? _lecturer : _student,
      'Akun Uji',
      'uji@x.test',
    ),
  );
  @override
  Future<AuthAccount?> restoreSession() async => null;
  @override
  Future<void> signOut() async {}
  @override
  Stream<void> get sessionEnded => const Stream.empty();
}

/// Pumps the e-learning page over [fake]. The picker returns [pick] after
/// the repository's own file check; opened links land in [launched].
Future<void> _pump(
  WidgetTester tester,
  _FakeLearning fake, {
  Locale locale = const Locale('id'),
  List<Uri>? launched,
  LearningFile pick = (name: 'Jawaban.pdf', size: 1024),
}) async {
  final container = ProviderContainer(
    overrides: [
      learningRepositoryProvider.overrideWithValue(fake),
      learningPickerProvider.overrideWithValue((storage) async {
        final checked = storage.stage(pick.name, pick.size);
        return LearningAttachment(
          checked.name,
          checked.size,
          read: () async => Uint8List(checked.size),
        );
      }),
      learningLauncherProvider.overrideWithValue((link) async {
        launched?.add(link);
        return true;
      }),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ElearningPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Back to the previous page, whatever the locale's tooltip says.
Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, dynamic> _fileRow(String id, String bucket, String path) => {
  'id': id,
  'bucket': bucket,
  'object_path': path,
  'filename': 'Modul 1.pdf',
  'media_type': 'application/pdf',
  'size_bytes': 2048,
};

Map<String, dynamic> _classRow(String id, {bool active = true}) => {
  'id': id,
  'section': 'A',
  'semesters': {'active': active},
  'courses': {'code': 'IF501', 'name': 'Pemrograman Mobile', 'credits': 3},
  'class_lecturers': [
    {
      'lecturers': {
        'profiles': {'full_name': 'Dosen Satu'},
      },
    },
    {
      'lecturers': {
        'profiles': {'full_name': 'Dosen Dua'},
      },
    },
  ],
};

Map<String, dynamic> _submissionRow({
  String enrollment = 'enr-1',
  Object? score,
  String? feedback,
}) => {
  'assignment_id': 'task-1',
  'enrollment_id': enrollment,
  'submitted_at': '2026-12-17T01:00:00+00:00',
  'score': score,
  'feedback': feedback,
  'attachment_objects': _fileRow(
    'file-$enrollment',
    'campus-submissions',
    '$_class/$_student/22222222-2222-4222-8222-222222222222.pdf',
  ),
};

/// PostgREST and Storage answered from memory.
class _Server {
  final requests = <http.Request>[];
  final routes = <String, http.Response Function(http.Request)>{};
  late final client = SupabaseClient(
    'http://kampusone.test',
    'sb_publishable_test',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      requests.add(request);
      final key = '${request.method} ${request.url.path}';
      final route = routes.entries
          .where((r) => key == r.key || key.startsWith(r.key))
          .firstOrNull;
      final response = route == null
          ? http.Response('not found', 404)
          : route.value(request);
      return http.Response.bytes(
        response.bodyBytes,
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    }),
  );

  static http.Response json(Object? body, [int status = 200]) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  List<String> get calls => [
    for (final r in requests) '${r.method} ${r.url.path}',
  ];
  Map<String, dynamic> body(String path) =>
      jsonDecode(requests.lastWhere((r) => r.url.path == path).body)
          as Map<String, dynamic>;

  SupabaseLearningRepository repository(UserRole role) =>
      SupabaseLearningRepository(
        client,
        role == UserRole.lecturer ? _lecturer : _student,
        role,
        () => _now,
        SupabaseLearningStorage(client),
      );
}

void main() {
  group('rows', () {
    test('classes keep the active semester and list their lecturers', () {
      final course = classFromRow(_classRow(_class))!;
      expect(course.id, _class);
      expect(course.title, 'Pemrograman Mobile');
      expect(course.lecturer, 'Dosen Dua, Dosen Satu');
      expect(course.credits, 3);
      expect(classFromRow(_classRow(_other, active: false)), isNull);
    });

    test('materials, assignments and announcements map their columns', () {
      final material = materialFromRow({
        'id': 'mat-1',
        'class_id': _class,
        'title': 'Materi',
        'description': 'Isi',
        'kind': 'video',
        'external_url': 'https://video.example/a',
        'published_at': '2026-12-16T02:00:00+00:00',
        'class_meetings': {'number': 3},
        'attachment_objects': _fileRow(
          'f',
          'campus-materials',
          '$_class/a.pdf',
        ),
      })!;
      expect(material.format, MaterialKind.video);
      expect(material.meeting, 3);
      expect(material.published, isTrue);
      expect(material.url.toString(), 'https://video.example/a');
      expect(material.attachment!.path, '$_class/a.pdf');
      expect(material.attachment!.pending, isFalse);
      expect(
        materialFromRow({
          ...{
            'id': 'x',
            'class_id': _class,
            'title': 't',
            'description': 'd',
            'external_url': null,
            'published_at': null,
            'class_meetings': {'number': 1},
            'attachment_objects': null,
          },
          'kind': 'podcast',
        }),
        isNull,
      );
      final draft = assignmentFromRow({
        'id': 'task-1',
        'class_id': _class,
        'title': 'Tugas',
        'instructions': 'Kerjakan',
        'max_score': 80,
        'due_at': '2026-12-20T10:00:00+00:00',
        'published_at': null,
        'class_meetings': {'number': 4},
        'attachment_objects': null,
      })!;
      expect(draft.published, isFalse);
      expect(draft.maximum, 80);
      expect(draft.deadline!.isUtc, isFalse);
      final news = announcementFromRow({
        'id': 'news',
        'class_id': _class,
        'title': 'Info',
        'body': 'Kelas pindah',
        'published_at': '2026-12-16T02:00:00+00:00',
        'class_meetings': {'number': 16},
      })!;
      expect(news.kind, LearningKind.announcement);
      expect(news.meeting, 16);
    });

    test('submissions keep score and feedback, even without a file row', () {
      final graded = submissionFromRow(
        _submissionRow(score: 88.5, feedback: 'Bagus'),
      );
      expect(graded.score, 88.5);
      expect(graded.feedback, 'Bagus');
      expect(graded.file.bucket, 'campus-submissions');
      final hidden = submissionFromRow({
        ..._submissionRow(),
        'attachment_objects': null,
      });
      expect(hidden.file.path, isNull);
      expect(hidden.score, isNull);
    });
  });

  group('errors', () {
    test('RPC refusals become learning issues', () {
      PostgrestException error(String code, [String message = 'x']) =>
          PostgrestException(message: message, code: code);
      expect(learningIssueOf(error('42501')), LearningIssue.forbidden);
      expect(learningIssueOf(error('22023')), LearningIssue.invalid);
      expect(
        learningIssueOf(error('23514', 'assignment_closed')),
        LearningIssue.deadline,
      );
      expect(
        learningIssueOf(error('23514', 'submission_graded')),
        LearningIssue.graded,
      );
      expect(
        learningIssueOf(error('23514', 'learning_item_in_use')),
        LearningIssue.inUse,
      );
      expect(
        learningIssueOf(error('23514', 'score_above_maximum')),
        LearningIssue.invalid,
      );
      expect(learningIssueOf(error('PGRST301')), isNull);
    });

    test('Storage refusals become file or access issues', () {
      StorageException error(String status) =>
          StorageException('x', statusCode: status);
      expect(learningStorageIssueOf(error('413')), LearningIssue.file);
      expect(learningStorageIssueOf(error('415')), LearningIssue.file);
      expect(learningStorageIssueOf(error('403')), LearningIssue.forbidden);
      expect(learningStorageIssueOf(error('404')), LearningIssue.forbidden);
      expect(learningStorageIssueOf(error('500')), isNull);
    });

    test('files are checked by name, type and size before upload', () {
      expect(_storage.stage(' Modul.PDF ', 10), (name: 'Modul.PDF', size: 10));
      for (final (name, size) in [
        ('page.html', 10),
        ('vector.svg', 10),
        ('noextension', 10),
        ('a/b.pdf', 10),
        ('empty.pdf', 0),
        ('big.pdf', 10 * 1024 * 1024 + 1),
      ]) {
        expect(
          () => _storage.stage(name, size),
          throwsA(LearningIssue.file),
          reason: name,
        );
      }
      expect(_storage.describe((name: 'a.pdf', size: 512)), 'a.pdf · 512 B');
      expect(_storage.describe((name: 'a.pdf', size: 2048)), 'a.pdf · 2.0 KB');
      expect(
        _storage.describe((name: 'a.mp4', size: 3 * 1024 * 1024)),
        'a.mp4 · 3.0 MB',
      );
    });

    test('items are checked like the demo store before anything is sent', () {
      expect(validLearningItem(_task), isTrue);
      expect(validLearningItem(_material), isTrue);
      LearningItem task({double maximum = 100, int meeting = 2}) =>
          LearningItem(
            id: '',
            classId: _class,
            kind: LearningKind.assignment,
            meeting: meeting,
            title: 'T',
            body: 'B',
            updated: _now,
            deadline: _now,
            maximum: maximum,
          );
      expect(validLearningItem(task(maximum: double.nan)), isFalse);
      expect(validLearningItem(task(maximum: 0)), isFalse);
      expect(validLearningItem(task(meeting: 17)), isFalse);
      expect(
        validLearningItem(
          LearningItem(
            id: '',
            classId: _class,
            kind: LearningKind.material,
            meeting: 1,
            title: 'Link',
            body: 'B',
            updated: _now,
            format: MaterialKind.link,
            url: Uri.parse('ftp://files.example/a'),
          ),
        ),
        isFalse,
      );
    });
  });

  group('repository', () {
    test(
      'student board reads own classes, published items and progress',
      () async {
        final server = _Server();
        server.routes.addAll({
          'GET /rest/v1/class_enrollments': (_) => _Server.json([
            {'class_id': _class},
          ]),
          'GET /rest/v1/course_classes': (_) => _Server.json([
            _classRow(_class),
            _classRow(_other, active: false),
          ]),
          'GET /rest/v1/learning_materials': (_) => _Server.json([
            {
              'id': 'mat-1',
              'class_id': _class,
              'title': 'Materi',
              'description': 'Isi',
              'kind': 'document',
              'external_url': null,
              'published_at': '2026-12-16T02:00:00+00:00',
              'class_meetings': {'number': 1},
              'attachment_objects': _fileRow(
                'file-1',
                'campus-materials',
                '$_class/a.pdf',
              ),
            },
          ]),
          'GET /rest/v1/assignments': (_) => _Server.json([
            {
              'id': 'task-1',
              'class_id': _class,
              'title': 'Tugas',
              'instructions': 'Kerjakan',
              'max_score': 100,
              'due_at': '2026-12-20T10:00:00+00:00',
              'published_at': '2026-12-16T02:00:00+00:00',
              'class_meetings': {'number': 2},
              'attachment_objects': null,
            },
          ]),
          'GET /rest/v1/class_announcements': (_) => _Server.json([]),
          'GET /rest/v1/assignment_submissions': (_) =>
              _Server.json([_submissionRow(score: 90, feedback: 'Bagus')]),
          'GET /rest/v1/learning_progress': (_) => _Server.json([
            {'material_id': 'mat-1'},
          ]),
        });
        final board = await server.repository(UserRole.student).board();
        expect(board.classes.single.id, _class);
        expect(board.items, hasLength(2));
        expect(board.progress(_class), 1);
        final task = board.item('task-1')!;
        expect(board.submission(task)!.feedback, 'Bagus');
        final own = server.requests.first.url;
        expect(own.path, '/rest/v1/class_enrollments');
        expect(own.queryParameters['student_id'], 'eq.$_student');
        expect(server.calls, isNot(contains('GET /rest/v1/class_lecturers')));
      },
    );

    test('lecturer board and roster count the class', () async {
      final server = _Server();
      server.routes.addAll({
        'GET /rest/v1/class_lecturers': (_) => _Server.json([
          {'class_id': _class},
        ]),
        'GET /rest/v1/course_classes': (_) => _Server.json([_classRow(_class)]),
        'GET /rest/v1/learning_materials': (_) => _Server.json([]),
        'GET /rest/v1/assignments': (_) => _Server.json([
          {
            'id': 'task-1',
            'class_id': _class,
            'title': 'Tugas',
            'instructions': 'Kerjakan',
            'max_score': 100,
            'due_at': '2026-12-20T10:00:00+00:00',
            'published_at': null,
            'class_meetings': {'number': 2},
            'attachment_objects': null,
          },
        ]),
        'GET /rest/v1/class_announcements': (_) => _Server.json([]),
        'GET /rest/v1/assignment_submissions': (_) => _Server.json([
          _submissionRow(),
          _submissionRow(enrollment: 'enr-2', score: 70),
        ]),
        'GET /rest/v1/class_enrollments': (request) =>
            request.url.queryParameters['select'] == 'class_id'
            ? _Server.json([
                {'class_id': _class},
                {'class_id': _class},
                {'class_id': _class},
              ])
            : _Server.json([
                {'id': 'enr-1', 'student_id': _student},
                {'id': 'enr-3', 'student_id': 'other'},
              ]),
        'GET /rest/v1/profiles': (_) => _Server.json([
          {'id': _student, 'full_name': 'Budi'},
          {'id': 'other', 'full_name': 'Ani'},
        ]),
      });
      final repo = server.repository(UserRole.lecturer);
      final board = await repo.board();
      final task = board.item('task-1')!;
      expect(task.published, isFalse);
      expect(board.received(task), hasLength(2));
      expect(board.rosterSizes[_class], 3);
      final rows = await repo.roster(task);
      expect([for (final r in rows) r.name], ['Ani', 'Budi']);
      expect(rows.first.submission, isNull);
      expect(rows.last.submission!.enrollmentId, 'enr-1');
      expect(
        server.requests.first.url.queryParameters['lecturer_id'],
        'eq.$_lecturer',
      );
    });

    test(
      'submit uploads to the student folder, registers and frees the old file',
      () async {
        final server = _Server();
        server.routes.addAll({
          'POST /storage/v1/object/campus-submissions/': (r) =>
              _Server.json({'Key': 'campus-submissions/${r.url.path}'}),
          'POST /rest/v1/rpc/register_learning_file': (_) =>
              _Server.json('att-2'),
          'POST /rest/v1/rpc/submit_assignment': (_) =>
              _Server.json('$_class/$_student/old.pdf'),
          'DELETE /storage/v1/object/campus-submissions': (_) =>
              _Server.json([]),
        });
        await server
            .repository(UserRole.student)
            .submit(
              _task,
              LearningAttachment(
                'Jawaban.pdf',
                3,
                read: () async => Uint8List.fromList([1, 2, 3]),
              ),
            );
        expect(server.calls.map((c) => c.split('/').take(4).join('/')), [
          'POST /storage/v1/object',
          'POST /rest/v1/rpc',
          'POST /rest/v1/rpc',
          'DELETE /storage/v1/object',
        ]);
        final upload = server.requests.first;
        final path = upload.url.path.replaceFirst(
          '/storage/v1/object/campus-submissions/',
          '',
        );
        expect(path, matches(RegExp('^$_class/$_student/$_uuid\\.pdf\$')));
        expect(upload.headers['x-upsert'], 'false');
        expect(
          utf8.decode(upload.bodyBytes, allowMalformed: true),
          contains('application/pdf'),
        );
        expect(server.body('/rest/v1/rpc/register_learning_file'), {
          'target_bucket': 'campus-submissions',
          'target_path': path,
          'file_name': 'Jawaban.pdf',
        });
        expect(server.body('/rest/v1/rpc/submit_assignment'), {
          'target_assignment': 'task-1',
          'submission_attachment': 'att-2',
        });
        expect(server.body('/storage/v1/object/campus-submissions'), {
          'prefixes': ['$_class/$_student/old.pdf'],
        });
      },
    );

    test('a refused submit is mapped and its upload discarded', () async {
      final server = _Server();
      server.routes.addAll({
        'POST /storage/v1/object/campus-submissions/': (r) =>
            _Server.json({'Key': r.url.path}),
        'POST /rest/v1/rpc/register_learning_file': (_) =>
            _Server.json('att-2'),
        'POST /rest/v1/rpc/submit_assignment': (_) => _Server.json({
          'code': '23514',
          'message': 'assignment_closed',
          'details': null,
          'hint': null,
        }, 400),
        'POST /rest/v1/rpc/discard_learning_file': (_) =>
            _Server.json('released'),
        'DELETE /storage/v1/object/campus-submissions': (_) => _Server.json([]),
      });
      await expectLater(
        server
            .repository(UserRole.student)
            .submit(
              _task,
              LearningAttachment(
                'Jawaban.pdf',
                1,
                read: () async => Uint8List(1),
              ),
            ),
        throwsA(LearningIssue.deadline),
      );
      expect(server.body('/rest/v1/rpc/discard_learning_file'), {
        'target_attachment': 'att-2',
      });
      final uploaded = server.requests.first.url.path.replaceFirst(
        '/storage/v1/object/campus-submissions/',
        '',
      );
      expect(server.body('/storage/v1/object/campus-submissions'), {
        'prefixes': [uploaded],
      });
    });

    test('a past deadline, a teacher or a bad grade sends nothing', () async {
      final server = _Server();
      final late = LearningItem(
        id: 'task-2',
        classId: _class,
        kind: LearningKind.assignment,
        meeting: 1,
        title: 'Tugas',
        body: 'B',
        updated: _now,
        deadline: _now.subtract(const Duration(minutes: 1)),
      );
      final file = LearningAttachment(
        'a.pdf',
        1,
        read: () async => Uint8List(1),
      );
      await expectLater(
        server.repository(UserRole.student).submit(late, file),
        throwsA(LearningIssue.deadline),
      );
      await expectLater(
        server.repository(UserRole.lecturer).submit(_task, file),
        throwsA(LearningIssue.forbidden),
      );
      for (final value in [-1.0, 101.0, double.nan, double.infinity]) {
        await expectLater(
          server.repository(UserRole.lecturer).grade(_task, 'enr-1', value, ''),
          throwsA(LearningIssue.invalid),
        );
      }
      await expectLater(
        server.repository(UserRole.student).grade(_task, 'enr-1', 90, ''),
        throwsA(LearningIssue.forbidden),
      );
      expect(server.requests, isEmpty);
    });

    test(
      'save uploads the material file, sends the item and frees the old file',
      () async {
        final server = _Server();
        server.routes.addAll({
          'POST /storage/v1/object/campus-materials/': (r) =>
              _Server.json({'Key': r.url.path}),
          'POST /rest/v1/rpc/register_learning_file': (_) =>
              _Server.json('att-1'),
          'POST /rest/v1/rpc/save_learning_item': (_) =>
              _Server.json({'id': 'mat-9', 'released': '$_class/old.pdf'}),
          'DELETE /storage/v1/object/campus-materials': (_) => _Server.json([]),
        });
        final saved = await server
            .repository(UserRole.lecturer)
            .save(
              LearningItem(
                id: '',
                classId: _class,
                kind: LearningKind.material,
                meeting: 5,
                title: ' Materi Baru ',
                body: 'Isi',
                updated: _now,
                format: MaterialKind.document,
                attachment: LearningAttachment(
                  'Slide.pptx',
                  2,
                  read: () async => Uint8List(2),
                ),
              ),
            );
        expect(saved.id, 'mat-9');
        expect(saved.attachment!.id, 'att-1');
        final upload = server.requests.first.url.path;
        expect(
          upload,
          matches(
            RegExp(
              '^/storage/v1/object/campus-materials/$_class/$_uuid\\.pptx\$',
            ),
          ),
        );
        expect(server.body('/rest/v1/rpc/save_learning_item'), {
          'target_item': null,
          'item_kind': 'material',
          'target_class': _class,
          'meeting_number': 5,
          'item_title': ' Materi Baru ',
          'item_body': 'Isi',
          'material_format': 'document',
          'item_link': null,
          'item_attachment': 'att-1',
          'item_due': null,
          'item_maximum': null,
          'item_publish': true,
        });
        expect(server.body('/storage/v1/object/campus-materials'), {
          'prefixes': ['$_class/old.pdf'],
        });
      },
    );

    test('a file type the bucket refuses stops before registering', () async {
      final server = _Server();
      server.routes['POST /storage/v1/object/campus-assignments/'] = (_) =>
          _Server.json({
            'statusCode': '415',
            'error': 'invalid_mime_type',
            'message': 'mime type is not supported',
          }, 415);
      await expectLater(
        server
            .repository(UserRole.lecturer)
            .save(
              LearningItem(
                id: 'task-1',
                classId: _class,
                kind: LearningKind.assignment,
                meeting: 2,
                title: 'Tugas',
                body: 'B',
                updated: _now,
                deadline: _now.add(const Duration(days: 1)),
                attachment: LearningAttachment(
                  'Soal.pdf',
                  1,
                  read: () async => Uint8List(1),
                ),
              ),
            ),
        throwsA(LearningIssue.file),
      );
      expect(server.calls, hasLength(1));
    });

    test('download signs a one-minute link that names the file', () async {
      final server = _Server();
      server.routes['POST /storage/v1/object/sign/campus-materials/'] = (r) =>
          _Server.json({
            'signedURL':
                '/object/sign/campus-materials/$_class/a.pdf?token=abc',
          });
      final link = await server
          .repository(UserRole.student)
          .download(_material.attachment!);
      expect(server.body(server.requests.single.url.path)['expiresIn'], 60);
      expect(
        link!.path,
        endsWith('/object/sign/campus-materials/$_class/a.pdf'),
      );
      expect(link.queryParameters['token'], 'abc');
      expect(link.queryParameters['download'], 'Modul 1.pdf');
      await expectLater(
        server
            .repository(UserRole.student)
            .download(const LearningAttachment('demo.pdf', 1)),
        throwsA(LearningIssue.forbidden),
      );
    });
  });

  group('providers', () {
    Future<ProviderContainer> signedIn(
      UserRole role, {
      bool demo = false,
    }) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_Account(role)),
          learningDemoProvider.overrideWithValue(demo),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).signIn('e', 'p');
      return container;
    }

    test('backend without a server configuration is unavailable', () async {
      final container = await signedIn(UserRole.student);
      Object? error;
      try {
        container.read(learningRepositoryProvider);
      } catch (e) {
        error = e;
      }
      expect(causedBy<FeatureUnavailable>(error!), isTrue);
      await expectLater(
        container.read(learningBoardProvider.future),
        throwsA(predicate((e) => causedBy<FeatureUnavailable>(e!))),
      );
    });

    test('backend uses the injected client for members only', () async {
      final client = _Server().client;
      ProviderContainer backend(UserRole role) {
        final container = ProviderContainer(
          overrides: [
            supabaseClientProvider.overrideWithValue(client),
            learningDemoProvider.overrideWithValue(false),
            sessionProvider.overrideWith(() => _FixedSession(role)),
            currentProfileProvider.overrideWithValue(
              const Profile(_student, 'Akun Uji', 'uji@x.test'),
            ),
          ],
          retry: (_, _) => null,
        );
        addTearDown(container.dispose);
        return container;
      }

      for (final role in [UserRole.student, UserRole.lecturer]) {
        final repo = backend(role).read(learningRepositoryProvider);
        expect(repo, isA<SupabaseLearningRepository>());
        expect(repo.teacher, role == UserRole.lecturer);
      }
      Object? error;
      try {
        backend(UserRole.admin).read(learningRepositoryProvider);
      } catch (e) {
        error = e;
      }
      expect(causedBy<LearningIssue>(error!), isTrue);
    });

    test('demo mode keeps the mock store for students and lecturers', () async {
      for (final role in [UserRole.student, UserRole.lecturer]) {
        final container = await signedIn(role, demo: true);
        expect(
          container.read(learningRepositoryProvider),
          isA<MockLearningRepository>(),
        );
      }
      final admin = await signedIn(UserRole.admin, demo: true);
      Object? error;
      try {
        admin.read(learningRepositoryProvider);
      } catch (e) {
        error = e;
      }
      expect(causedBy<LearningIssue>(error!), isTrue);
    });
  });

  for (final role in [UserRole.student, UserRole.lecturer]) {
    testWidgets('backend ${role.name} route opens e-learning', (tester) async {
      final fake = _FakeLearning(
        teacher: role == UserRole.lecturer,
        current: const LearningBoard(classes: [_course], items: []),
      );
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(_Server().client),
          sessionProvider.overrideWith(() => _FixedSession(role)),
          learningRepositoryProvider.overrideWithValue(fake),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              routerConfig: ref.watch(routerProvider),
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      );
      container.read(routerProvider).go('/elearning');
      await tester.pumpAndSettle();
      expect(find.byType(ElearningPage), findsOneWidget);
      expect(find.byType(NotConnectedView), findsNothing);
      expect(find.textContaining('Pemrograman Mobile'), findsWidgets);
    });
  }

  group('backend pages', () {
    testWidgets('lecturer publishes a material with a file', (tester) async {
      final fake = _FakeLearning(
        teacher: true,
        current: const LearningBoard(
          classes: [_course],
          items: [],
          rosterSizes: {_class: 2},
        ),
      );
      await _pump(tester, fake, pick: (name: 'Modul Baru.pdf', size: 2048));
      expect(find.text('0 · E-Learning'), findsOneWidget);
      await _tap(tester, find.textContaining('Pemrograman Mobile'));
      await _tap(tester, find.text('Tambah Materi'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Judul'),
        'Materi 1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Isi atau instruksi'),
        'Bacaan minggu pertama',
      );
      await _tap(tester, find.byType(DropdownButtonFormField<MaterialKind>));
      await _tap(tester, find.text('Dokumen').last);
      await _tap(tester, find.text('Pilih lampiran'));
      expect(find.text('Modul Baru.pdf · 2.0 KB'), findsOneWidget);
      await _tap(tester, find.text('Simpan'));
      expect(find.text('Tersimpan'), findsOneWidget);
      expect(find.text('Materi 1'), findsOneWidget);
      final saved = fake.saved.single;
      expect(saved.kind, LearningKind.material);
      expect(saved.format, MaterialKind.document);
      expect(saved.published, isTrue);
      expect(saved.attachment!.pending, isTrue);
      expect(saved.attachment!.name, 'Modul Baru.pdf');
      expect(fake.loads, greaterThan(1));
    });

    testWidgets('student downloads the material and submits the task', (
      tester,
    ) async {
      final launched = <Uri>[];
      final fake = _FakeLearning(
        teacher: false,
        current: LearningBoard(
          classes: const [_course],
          items: [_material, _task],
        ),
      );
      await _pump(tester, fake, launched: launched);
      await _tap(tester, find.text('Materi Pengantar'));
      expect(find.text('Modul 1.pdf · 2.0 KB'), findsOneWidget);
      expect(find.textContaining('Mode demo'), findsNothing);
      await _tap(tester, find.text('Unduh berkas'));
      expect(launched.single.queryParameters['download'], 'Modul 1.pdf');
      await _tap(tester, find.text('Tandai sudah dipelajari'));
      expect(find.text('Sudah dipelajari'), findsOneWidget);
      await _back(tester);
      await _back(tester);
      expect(find.text('Progres belajar · 100%'), findsOneWidget);
      await _tap(tester, find.text('Tugas Rancangan'));
      expect(find.text('Belum dikumpulkan'), findsOneWidget);
      await _tap(tester, find.text('Pilih lampiran'));
      expect(find.text('Jawaban.pdf · 1.0 KB'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Kumpulkan tugas'));
      expect(fake.submitted.single.name, 'Jawaban.pdf');
      expect(fake.submitted.single.pending, isTrue);
      expect(find.text('Dikumpulkan'), findsOneWidget);
      expect(find.text('Ubah pengumpulan'), findsOneWidget);
    });

    testWidgets('lecturer grades a submission with feedback', (tester) async {
      final fake = _FakeLearning(
        teacher: true,
        current: LearningBoard(
          classes: const [_course],
          items: [_task],
          submissions: {
            'task-1': [_handIn()],
          },
          rosterSizes: const {_class: 2},
        ),
      )..rows = [(id: 'enr-1', name: 'Budi Santoso', submission: _handIn())];
      await _pump(tester, fake);
      await _tap(tester, find.textContaining('Pemrograman Mobile'));
      expect(find.textContaining(' · 1/2'), findsOneWidget);
      await _tap(tester, find.text('Tugas Rancangan'));
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Jawaban.pdf · 1.0 KB'), findsOneWidget);
      await _tap(tester, find.text('Beri nilai'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nilai / 100.0'),
        '88',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Feedback'),
        'Bagus',
      );
      await _tap(tester, find.text('Simpan'));
      expect(fake.graded.single, ('enr-1', 88.0, 'Bagus'));
      expect(find.text('88.0 / 100.0 · Bagus'), findsOneWidget);
      expect(find.text('Dinilai'), findsOneWidget);
    });

    testWidgets('student sees score and feedback, and graded work is locked', (
      tester,
    ) async {
      final fake = _FakeLearning(
        teacher: false,
        current: LearningBoard(
          classes: const [_course],
          items: [_task],
          submissions: {
            'task-1': [_handIn(score: 88, feedback: 'Bagus')],
          },
        ),
      );
      await _pump(tester, fake);
      await _tap(tester, find.textContaining('Pemrograman Mobile'));
      await _tap(tester, find.text('Tugas Rancangan'));
      expect(find.text('Dinilai'), findsOneWidget);
      expect(find.text('Nilai 88.0 / 100.0\nFeedback · Bagus'), findsOneWidget);
      expect(find.text('Pilih lampiran'), findsNothing);
      expect(find.text('Ubah pengumpulan'), findsNothing);
    });

    testWidgets('a failed load shows a generic message and retries', (
      tester,
    ) async {
      final fake = _FakeLearning(
        teacher: false,
        current: const LearningBoard(classes: [_course], items: []),
      )..loadError = StateError('secret detail');
      await _pump(tester, fake);
      expect(find.text('Data tidak dapat dimuat.'), findsOneWidget);
      expect(find.textContaining('secret'), findsNothing);
      fake.loadError = null;
      await _tap(tester, find.text('Coba lagi'));
      expect(find.textContaining('Pemrograman Mobile'), findsOneWidget);
    });

    testWidgets('a deleted item that students used is kept with a reason', (
      tester,
    ) async {
      final fake = _FakeLearning(
        teacher: true,
        current: LearningBoard(classes: const [_course], items: [_material]),
      )..actionError = LearningIssue.inUse;
      await _pump(tester, fake);
      await _tap(tester, find.textContaining('Pemrograman Mobile'));
      await _tap(tester, find.byType(PopupMenuButton<bool>));
      await _tap(tester, find.text('Hapus item ini?'));
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      expect(
        find.text(
          'Mahasiswa sudah mempelajari atau mengumpulkan item ini. '
          'Ubah ke draf untuk menyembunyikannya.',
        ),
        findsOneWidget,
      );
      expect(find.text('Materi Pengantar'), findsOneWidget);
    });

    testWidgets('English labels and refusals for a student', (tester) async {
      final fake = _FakeLearning(
        teacher: false,
        current: LearningBoard(
          classes: const [_course],
          items: [_material, _task],
        ),
      )..actionError = LearningIssue.deadline;
      await _pump(tester, fake, locale: const Locale('en'));
      expect(find.text('Assignments due soon'), findsOneWidget);
      await _tap(tester, find.text('Materi Pengantar'));
      expect(find.text('Download file'), findsOneWidget);
      expect(find.text('Mark as studied'), findsOneWidget);
      await _back(tester);
      await _back(tester);
      await _tap(tester, find.text('Tugas Rancangan'));
      expect(find.text('Not submitted'), findsOneWidget);
      await _tap(tester, find.text('Choose attachment'));
      await _tap(
        tester,
        find.widgetWithText(FilledButton, 'Submit assignment'),
      );
      expect(find.text('Past deadline'), findsOneWidget);
    });

    testWidgets('a file type the server refuses is explained in English', (
      tester,
    ) async {
      final fake = _FakeLearning(
        teacher: false,
        current: LearningBoard(classes: const [_course], items: [_task]),
      );
      await _pump(
        tester,
        fake,
        locale: const Locale('en'),
        pick: (name: 'page.html', size: 10),
      );
      await _tap(tester, find.text('Tugas Rancangan'));
      await _tap(tester, find.text('Choose attachment'));
      expect(
        find.text(
          'Use PDF, Office or ODF documents, text, CSV, images, ZIP or MP4, '
          'up to 10 MiB.',
        ),
        findsOneWidget,
      );
      expect(fake.submitted, isEmpty);
    });
  });
}
