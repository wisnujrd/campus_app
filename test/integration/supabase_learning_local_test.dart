import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/elearning/repositories/supabase_learning_repository.dart';
import 'package:campus_app/features/elearning/services/supabase_learning_storage.dart';
import 'package:campus_app/features/notifications/repositories/supabase_notification_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the e-learning adapter, its RPCs and the Storage policies
/// against the local stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/learning_local.ps1
/// creates two lecturers, two students and two classes in the active
/// semester (X: lecturer A with both students, Y: lecturer B with student B),
/// passes them in through the environment, runs this file and deletes
/// everything again, Storage objects included.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null ? 'Run supabase/tests/learning_local.ps1' : false;
  final classX = env['KAMPUSONE_LRN_CLASS_X'] ?? '';
  final classY = env['KAMPUSONE_LRN_CLASS_Y'] ?? '';

  final clients = <SupabaseClient>[];
  SupabaseClient connect() {
    final client = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(client);
    return client;
  }

  Future<_Session> signIn(
    String who,
    UserRole role, {
    DateTime Function() clock = DateTime.now,
  }) async {
    final client = connect();
    final response = await client.auth.signInWithPassword(
      email: env['KAMPUSONE_LRN_${who}_EMAIL']!,
      password: env['KAMPUSONE_LRN_PASSWORD']!,
    );
    final id = response.user!.id;
    return _Session(
      client,
      id,
      SupabaseLearningRepository(
        client,
        id,
        role,
        clock,
        SupabaseLearningStorage(client),
      ),
    );
  }

  late _Session la, lb, sa, sb;
  setUp(() async {
    if (url == null) return;
    la = await signIn('LA', UserRole.lecturer);
    lb = await signIn('LB', UserRole.lecturer);
    sa = await signIn('SA', UserRole.student);
    sb = await signIn('SB', UserRole.student);
  });

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
  });

  LearningItem material(
    String title, {
    String? id,
    String? classId,
    bool published = true,
    LearningAttachment? attachment,
  }) => LearningItem(
    id: id ?? '',
    classId: classId ?? classX,
    kind: LearningKind.material,
    meeting: 3,
    title: title,
    body: 'Bacaan wajib pertemuan 3',
    updated: DateTime.now(),
    published: published,
    format: MaterialKind.document,
    attachment: attachment,
  );

  LearningItem assignment(
    String title, {
    String? id,
    required DateTime deadline,
    double maximum = 100,
    LearningAttachment? attachment,
  }) => LearningItem(
    id: id ?? '',
    classId: classX,
    kind: LearningKind.assignment,
    meeting: 4,
    title: title,
    body: 'Unggah rancangan layar dalam PDF',
    updated: DateTime.now(),
    deadline: deadline,
    maximum: maximum,
    attachment: attachment,
  );

  Future<List<String>> notices(_Session who, String entity) async => [
    for (final row
        in await who.client
            .from('notifications')
            .select('event_key')
            .eq('recipient_id', who.id)
            .eq('entity_id', entity)
            .order('created_at', ascending: true))
      row['event_key'] as String,
  ];

  Future<String> fetch(Uri link) async {
    final response = await http.get(link);
    expect(response.statusCode, 200);
    return utf8.decode(response.bodyBytes);
  }

  Future<List<String>> folder(_Session who, String bucket, String path) async =>
      [for (final o in await who.storage(bucket).list(path: path)) o.name];

  Matcher refused(String code) =>
      throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

  group('E-Learning Supabase lokal', skip: skip, () {
    test('classes come from teaching and enrollment', () async {
      final teacher = await la.repo.board();
      expect(teacher.classes.map((c) => c.id), [classX]);
      expect(teacher.classes.single.code, env['KAMPUSONE_LRN_CODE']);
      expect(teacher.classes.single.lecturer, 'Uji E-Learning LA');
      expect(teacher.items, isEmpty);
      expect(teacher.rosterSizes[classX], 2);
      expect((await lb.repo.board()).classes.map((c) => c.id), [classY]);

      final student = await sa.repo.board();
      expect(student.classes.map((c) => c.id), [classX]);
      expect(student.classes.single.lecturer, 'Uji E-Learning LA');
      expect(student.progress(classX), 0);
      expect((await sb.repo.board()).classes.map((c) => c.id).toSet(), {
        classX,
        classY,
      });
    });

    test(
      'a material moves from draft to published with a private file',
      () async {
        final text = '%PDF-1.4\n% Modul uji ${_uuid()}\n';
        final draft = await la.repo.save(
          material(
            '  Modul Pertemuan 3 ',
            published: false,
            attachment: _file('Modul 3.pdf', text),
          ),
        );
        final file = draft.attachment!;
        expect(file.pending, isFalse);
        expect(file.bucket, 'campus-materials');
        expect(file.path, matches(RegExp('^$classX/$_uuidPattern\\.pdf\$')));

        // A draft and its file stay with the lecturer.
        expect((await sa.repo.board()).item(draft.id), isNull);
        await expectLater(
          sa.repo.download(file),
          throwsA(LearningIssue.forbidden),
        );
        expect(await notices(sa, draft.id), isEmpty);
        final own = (await la.repo.board()).item(draft.id)!;
        expect(own.published, isFalse);
        expect(own.title, 'Modul Pertemuan 3');
        expect(own.meeting, 3);
        expect(own.attachment!.name, 'Modul 3.pdf');
        expect(own.attachment!.size, utf8.encode(text).length);

        await la.repo.save(
          material(
            'Modul Pertemuan 3',
            id: draft.id,
            attachment: own.attachment,
          ),
        );
        final seen = (await sa.repo.board()).item(draft.id)!;
        expect(seen.published, isTrue);
        expect(seen.attachment!.name, 'Modul 3.pdf');
        final link = (await sa.repo.download(seen.attachment!))!;
        expect(link.queryParameters['download'], 'Modul 3.pdf');
        expect(await fetch(link), text);
        expect(await notices(sa, draft.id), ['learningPublished']);
        expect(await notices(sb, draft.id), ['learningPublished']);
        await expectLater(
          lb.repo.download(seen.attachment!),
          throwsA(LearningIssue.forbidden),
        );

        await sa.repo.mark(seen);
        await sa.repo.mark(seen);
        final studied = await sa.repo.board();
        expect(studied.isStudied(seen), isTrue);
        expect(studied.progress(classX), 1);
        expect((await sb.repo.board()).progress(classX), 0);

        // Studied material stays; the lecturer hides it as a draft instead.
        await expectLater(la.repo.remove(seen), throwsA(LearningIssue.inUse));
        final replaced = await la.repo.save(
          material(
            'Modul Pertemuan 3',
            id: draft.id,
            published: false,
            attachment: _file('Modul 3 revisi.pdf', '%PDF-1.4 revisi'),
          ),
        );
        expect((await sa.repo.board()).item(draft.id), isNull);
        await expectLater(
          sa.repo.download(replaced.attachment!),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          sa.client.rpc<bool>(
            'mark_learning_material',
            params: {'target_material': draft.id},
          ),
          refused('42501'),
        );
        // The replaced file is released and deleted.
        await expectLater(
          la.repo.download(file),
          throwsA(LearningIssue.forbidden),
        );
        expect(
          await folder(la, 'campus-materials', classX),
          isNot(contains(file.path!.split('/').last)),
        );
        expect(
          await fetch((await la.repo.download(replaced.attachment!))!),
          '%PDF-1.4 revisi',
        );
      },
    );

    test(
      'Storage takes class files of known types in app-named paths',
      () async {
        final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n'));
        Future<String?> upload(
          _Session who,
          String bucket,
          String path, {
          Uint8List? bytes,
          String type = 'application/pdf',
          bool upsert = false,
        }) => _refusal(
          () => who
              .storage(bucket)
              .uploadBinary(
                path,
                bytes ?? pdf,
                fileOptions: FileOptions(contentType: type, upsert: upsert),
              ),
        );

        expect(
          await upload(sa, 'campus-materials', '$classX/${_uuid()}.pdf'),
          '403',
        );
        expect(
          await upload(la, 'campus-materials', '$classY/${_uuid()}.pdf'),
          '403',
        );
        expect(
          await upload(la, 'campus-materials', '$classX/notes.pdf'),
          '403',
        );
        expect(
          await upload(
            la,
            'campus-materials',
            '$classX/${_uuid()}.html',
            bytes: Uint8List.fromList(utf8.encode('<p>x</p>')),
            type: 'text/html',
          ),
          '415',
        );
        expect(
          await upload(
            la,
            'campus-assignments',
            '$classX/${_uuid()}.svg',
            bytes: Uint8List.fromList(utf8.encode('<svg/>')),
            type: 'image/svg+xml',
          ),
          '415',
        );
        expect(
          await upload(
            la,
            'campus-assignments',
            '$classX/${_uuid()}.pdf',
            bytes: Uint8List(SupabaseLearningStorage.maxBytes + 1),
          ),
          '413',
        );
        expect(
          await upload(
            sb,
            'campus-submissions',
            '$classX/${sa.id}/${_uuid()}.pdf',
          ),
          '403',
        );
        expect(
          await upload(
            sa,
            'campus-submissions',
            '$classY/${sa.id}/${_uuid()}.pdf',
          ),
          '403',
        );

        // An upload nobody registered: private, not overwritable, deletable.
        final loose = '$classX/${_uuid()}.pdf';
        expect(await upload(la, 'campus-materials', loose), isNull);
        expect(
          await upload(la, 'campus-materials', loose, upsert: true),
          isNotNull,
        );
        expect(
          await _refusal(
            () => sa.storage('campus-materials').createSignedUrl(loose, 60),
          ),
          '404',
        );
        await expectLater(
          sa.client.rpc<String>(
            'register_learning_file',
            params: {
              'target_bucket': 'campus-materials',
              'target_path': loose,
              'file_name': 'Modul.pdf',
            },
          ),
          refused('42501'),
        );
        await expectLater(
          la.client.rpc<String>(
            'register_learning_file',
            params: {
              'target_bucket': 'campus-materials',
              'target_path': loose,
              'file_name': '../Modul.pdf',
            },
          ),
          refused('22023'),
        );
        await expectLater(
          la.client.rpc<String>(
            'register_learning_file',
            params: {
              'target_bucket': 'campus-materials',
              'target_path': '$classX/${_uuid()}.pdf',
              'file_name': 'Hilang.pdf',
            },
          ),
          refused('22023'),
        );
        expect(
          await la.storage('campus-materials').remove([loose]),
          hasLength(1),
        );

        // A registered file cannot be deleted directly, only with its item.
        final item = await la.repo.save(
          material(
            'Modul Sementara',
            published: false,
            attachment: _file('Sementara.pdf', '%PDF-1.4 sementara'),
          ),
        );
        final path = item.attachment!.path!;
        expect(await la.storage('campus-materials').remove([path]), isEmpty);
        expect(await la.repo.download(item.attachment!), isNotNull);
        await la.repo.remove(item);
        await expectLater(
          la.repo.download(item.attachment!),
          throwsA(LearningIssue.forbidden),
        );
        expect(
          await la.client
              .from('attachment_objects')
              .select('id')
              .eq('id', item.attachment!.id!),
          isEmpty,
        );
      },
    );

    test('an assignment is submitted, revised, graded and locked', () async {
      final task = await la.repo.save(
        assignment(
          'Tugas Rancangan',
          deadline: DateTime.now().add(const Duration(days: 2)),
          attachment: _file('Soal.pdf', '%PDF-1.4 soal'),
        ),
      );
      expect(task.attachment!.bucket, 'campus-assignments');
      final seen = (await sa.repo.board()).item(task.id)!;
      expect(
        seen.deadline!.difference(task.deadline!).inMilliseconds.abs(),
        lessThan(1000),
      );
      expect(seen.maximum, 100);
      expect(
        await fetch((await sa.repo.download(seen.attachment!))!),
        '%PDF-1.4 soal',
      );

      await sa.repo.submit(seen, _file('Jawaban v1.pdf', '%PDF-1.4 v1'));
      final first = (await sa.repo.board()).submission(seen)!;
      expect(first.file.name, 'Jawaban v1.pdf');
      expect(first.file.path, startsWith('$classX/${sa.id}/'));
      await sa.repo.submit(seen, _file('Jawaban v2.pdf', '%PDF-1.4 v2'));
      final second = (await sa.repo.board()).submission(seen)!;
      expect(second.file.name, 'Jawaban v2.pdf');
      expect(second.score, isNull);
      await expectLater(
        sa.repo.download(first.file),
        throwsA(LearningIssue.forbidden),
      );
      final kept = [second.file.path!.split('/').last];
      expect(await folder(sa, 'campus-submissions', '$classX/${sa.id}'), kept);

      // A classmate sees neither the submission nor its file.
      final peer = await sb.repo.board();
      expect(peer.submission(task), isNull);
      expect(peer.received(task), isEmpty);
      await expectLater(
        sb.repo.download(second.file),
        throwsA(LearningIssue.forbidden),
      );
      expect(
        await sb.client
            .from('attachment_objects')
            .select('id')
            .eq('id', second.file.id!),
        isEmpty,
      );

      final rows = await la.repo.roster(task);
      expect(rows.map((r) => r.name), [
        'Uji E-Learning SA',
        'Uji E-Learning SB',
      ]);
      expect(rows.last.submission, isNull);
      final handedIn = rows.first;
      expect(handedIn.submission!.file.name, 'Jawaban v2.pdf');
      expect(
        await fetch((await la.repo.download(handedIn.submission!.file))!),
        '%PDF-1.4 v2',
      );

      await expectLater(
        lb.repo.grade(task, handedIn.id, 90, 'Bukan kelas saya'),
        throwsA(LearningIssue.forbidden),
      );
      await expectLater(
        lb.repo.download(handedIn.submission!.file),
        throwsA(LearningIssue.forbidden),
      );
      await expectLater(
        la.client.rpc<void>(
          'grade_submission',
          params: {
            'target_assignment': task.id,
            'target_enrollment': handedIn.id,
            'submission_score': 101,
            'submission_feedback': '',
          },
        ),
        refused('22023'),
      );

      await la.repo.grade(task, handedIn.id, 88.5, 'Rancangan rapi');
      final graded = (await sa.repo.board()).submission(seen)!;
      expect(graded.score, 88.5);
      expect(graded.feedback, 'Rancangan rapi');
      expect(await notices(sa, task.id), ['learningPublished', 'feedback']);
      expect(await notices(sb, task.id), ['learningPublished']);
      final shown = await SupabaseNotificationRepository(
        sa.client,
        sa.id,
        UserRole.student,
      ).list();
      expect(
        [
          for (final n in shown)
            if (n.reference == task.id) n.detail,
        ],
        ['Tugas Rancangan', 'Tugas Rancangan'],
      );
      expect(
        await sb.client
            .from('assignment_submissions')
            .select('feedback')
            .eq('assignment_id', task.id),
        isEmpty,
      );

      // Graded work is locked, its file kept; the maximum stays above scores
      // and a used assignment is kept.
      await expectLater(
        sa.repo.submit(seen, _file('Jawaban v3.pdf', '%PDF-1.4 v3')),
        throwsA(LearningIssue.graded),
      );
      expect(await folder(sa, 'campus-submissions', '$classX/${sa.id}'), kept);
      await expectLater(
        la.repo.save(
          assignment(
            'Tugas Rancangan',
            id: task.id,
            deadline: task.deadline!,
            maximum: 50,
            attachment: task.attachment,
          ),
        ),
        throwsA(LearningIssue.invalid),
      );
      await expectLater(la.repo.remove(task), throwsA(LearningIssue.inUse));
    });

    test(
      'late work, other classes and anonymous callers are refused',
      () async {
        final late = await la.repo.save(
          assignment(
            'Tugas Lewat Batas',
            deadline: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
        );
        await expectLater(
          sa.repo.submit(late, _file('Terlambat.pdf', '%PDF-1.4 late')),
          throwsA(LearningIssue.deadline),
        );
        // A client whose clock runs behind still meets the server's deadline,
        // and its upload is discarded.
        final before = await folder(
          sa,
          'campus-submissions',
          '$classX/${sa.id}',
        );
        final behind = await signIn(
          'SA',
          UserRole.student,
          clock: () => DateTime.now().subtract(const Duration(hours: 1)),
        );
        await expectLater(
          behind.repo.submit(late, _file('Terlambat.pdf', '%PDF-1.4 late')),
          throwsA(LearningIssue.deadline),
        );
        expect(
          await folder(sa, 'campus-submissions', '$classX/${sa.id}'),
          before,
        );
        expect(
          await sa.client
              .from('assignment_submissions')
              .select('assignment_id')
              .eq('assignment_id', late.id),
          isEmpty,
        );

        final other = await lb.repo.save(
          material(
            'Modul Kelas B',
            classId: classY,
            attachment: _file('Modul B.pdf', '%PDF-1.4 kelas b'),
          ),
        );
        expect((await sb.repo.board()).item(other.id), isNotNull);
        expect((await sa.repo.board()).item(other.id), isNull);
        await expectLater(
          sa.repo.download(other.attachment!),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          sa.client.rpc<bool>(
            'mark_learning_material',
            params: {'target_material': other.id},
          ),
          refused('42501'),
        );
        await expectLater(
          la.repo.save(material('Bukan kelas saya', classId: classY)),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          sa.client.rpc<Map<String, dynamic>>(
            'save_learning_item',
            params: {
              'target_item': null,
              'item_kind': 'announcement',
              'target_class': classX,
              'meeting_number': 1,
              'item_title': 'Bukan dosen',
              'item_body': 'Isi',
              'item_publish': true,
            },
          ),
          refused('42501'),
        );

        final anonymous = connect();
        await expectLater(
          anonymous.from('learning_materials').select('id'),
          refused('42501'),
        );
        await expectLater(
          anonymous.rpc<String>(
            'register_learning_file',
            params: {
              'target_bucket': 'campus-materials',
              'target_path': other.attachment!.path,
              'file_name': 'x.pdf',
            },
          ),
          refused('42501'),
        );
        expect(
          await _refusal(
            () => anonymous.storage
                .from('campus-materials')
                .createSignedUrl(other.attachment!.path!, 60),
          ),
          isNotNull,
        );
        expect(
          await _refusal(
            () => anonymous.storage
                .from('campus-materials')
                .uploadBinary(
                  '$classY/${_uuid()}.pdf',
                  Uint8List.fromList(utf8.encode('%PDF-1.4')),
                  fileOptions: const FileOptions(
                    contentType: 'application/pdf',
                  ),
                ),
          ),
          isNotNull,
        );
      },
    );
  });
}

class _Session {
  _Session(this.client, this.id, this.repo);
  final SupabaseClient client;
  final String id;
  final SupabaseLearningRepository repo;

  StorageFileApi storage(String bucket) => client.storage.from(bucket);
}

const _uuidPattern =
    '[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}';
final _random = Random.secure();

/// A v4 UUID, the shape the policies expect in object names.
String _uuid() {
  final b = List<int>.generate(16, (_) => _random.nextInt(256));
  b[6] = b[6] & 0x0f | 0x40;
  b[8] = b[8] & 0x3f | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// A picked file the repository uploads on save or submit.
LearningAttachment _file(String name, String text) {
  final bytes = Uint8List.fromList(utf8.encode(text));
  return LearningAttachment(name, bytes.length, read: () async => bytes);
}

/// The Storage status code of a refusal, or null when [run] succeeds.
Future<String?> _refusal(Future<Object?> Function() run) async {
  try {
    await run();
    return null;
  } on StorageException catch (error) {
    return error.statusCode;
  }
}
