import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/elearning/repositories/supabase_elearning_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the E-Learning adapter, RPCs and private file flow against
/// the local Supabase stack. Skipped in a normal `flutter test`.
/// supabase/tests/elearning_local.ps1 creates temporary accounts and a class,
/// passes them through the environment, runs this file and cleans up.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final classId = env['KAMPUSONE_ELEARN_CLASS'] ?? '';
  final skip = url == null || classId.isEmpty
      ? 'Run supabase/tests/elearning_local.ps1'
      : false;

  final clients = <SupabaseClient>[];
  Future<(SupabaseClient, SupabaseElearningRepository)> signIn(
    String who,
    UserRole role,
  ) async {
    final client = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(client);
    final response = await client.auth.signInWithPassword(
      email: env['KAMPUSONE_ELEARN_${who}_EMAIL']!,
      password: env['KAMPUSONE_ELEARN_PASSWORD']!,
    );
    return (
      client,
      SupabaseElearningRepository(client, response.user!.id, role),
    );
  }

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
  });

  LearningUpload file(String name, String text) {
    final bytes = Uint8List.fromList(utf8.encode(text));
    return LearningUpload(
      name: name,
      size: bytes.length,
      bytes: bytes,
      mediaType: 'application/pdf',
    );
  }

  LearningItem item({
    String id = '',
    required LearningKind kind,
    required int meeting,
    required String title,
    required String body,
    required DateTime now,
    bool published = true,
    MaterialKind format = MaterialKind.text,
    Uri? link,
    DateTime? deadline,
    double maximum = 100,
  }) => LearningItem(
    id: id,
    classId: classId,
    kind: kind,
    meeting: meeting,
    title: title,
    body: body,
    updated: now,
    published: published,
    format: format,
    url: link,
    deadline: deadline,
    maximum: maximum,
  );

  group('E-Learning Supabase lokal', skip: skip, () {
    test(
      'materials, progress, private files and publication notices',
      () async {
        final (clientA, studentA) = await signIn('SA', UserRole.student);
        final (_, studentB) = await signIn('SB', UserRole.student);
        final (_, lecturer) = await signIn('L1', UserRole.lecturer);
        final (_, foreign) = await signIn('L2', UserRole.lecturer);
        final now = lecturer.now();

        expect((await lecturer.classes()).single.id, classId);
        expect(await foreign.classes(), isEmpty);
        expect(await studentA.items(classId), isEmpty);

        final draft = await lecturer.save(
          item(
            kind: LearningKind.material,
            meeting: 1,
            title: 'Draf panduan',
            body: 'Belum terbit',
            now: now,
            published: false,
          ),
        );
        expect(draft.published, isFalse);
        expect(await studentA.items(classId), isEmpty);
        await expectLater(
          foreign.save(
            item(
              kind: LearningKind.material,
              meeting: 1,
              title: 'Bukan kelasnya',
              body: 'Tolak',
              now: now,
            ),
          ),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          lecturer.save(
            item(
              kind: LearningKind.material,
              meeting: 1,
              title: 'Tautan rusak',
              body: 'Tanpa URL',
              now: now,
              format: MaterialKind.link,
            ),
          ),
          throwsA(LearningIssue.invalid),
        );

        final material = await lecturer.save(
          item(
            kind: LearningKind.material,
            meeting: 2,
            title: 'Modul PDF',
            body: 'Bacaan minggu kedua',
            now: now,
            format: MaterialKind.document,
          ),
          upload: file('modul.pdf', '%PDF-1.4 modul'),
        );
        expect(material.attachment?.name, 'modul.pdf');
        expect(material.attachmentId, isNotNull);

        final link = await lecturer.save(
          item(
            kind: LearningKind.material,
            meeting: 2,
            title: 'Video pengantar',
            body: 'Tonton video',
            now: now,
            format: MaterialKind.video,
            link: Uri.parse('https://example.com/video'),
          ),
        );
        expect(link.url.toString(), 'https://example.com/video');

        final publishedDraft = await lecturer.save(
          item(
            id: draft.id,
            kind: LearningKind.material,
            meeting: 1,
            title: 'Panduan terbit',
            body: 'Sudah terbit',
            now: now,
            published: true,
          ),
        );
        expect(publishedDraft.published, isTrue);

        final announcement = await lecturer.save(
          item(
            kind: LearningKind.announcement,
            meeting: 3,
            title: 'Kelas pindah',
            body: 'Pindah ke A.201',
            now: now,
          ),
        );
        final visible = await studentA.items(classId);
        expect(
          visible.map((row) => row.id),
          containsAll([material.id, link.id, draft.id, announcement.id]),
        );
        final seen = visible.firstWhere((row) => row.id == material.id);
        expect(seen.attachment?.name, 'modul.pdf');
        expect(seen.attachmentId, isNotNull);

        expect(await studentB.items(classId), isEmpty);
        expect(await studentA.studied(seen), isFalse);
        expect(await studentA.progress(classId), 0);
        await studentA.mark(seen);
        await studentA.mark(seen);
        expect(await studentA.studied(seen), isTrue);
        expect(await studentA.progress(classId), closeTo(1 / 3, 0.001));
        await expectLater(
          studentB.mark(seen),
          throwsA(LearningIssue.forbidden),
        );

        final signed = await studentA.fileUrl(material.attachmentId!);
        expect(signed, isNotNull);
        final response = await http.get(Uri.parse(signed!));
        expect(response.statusCode, 200);
        expect(utf8.decode(response.bodyBytes), contains('%PDF-1.4 modul'));
        await expectLater(
          studentB.fileUrl(material.attachmentId!),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          foreign.fileUrl(material.attachmentId!),
          throwsA(LearningIssue.forbidden),
        );

        final notices = await clientA
            .from('notifications')
            .select('event_key,entity_id')
            .eq('event_key', 'learningPublished');
        final notified = notices.map((row) => row['entity_id']).toSet();
        expect(notified, containsAll([material.id, link.id, draft.id]));
        expect(notified, contains(announcement.id));

        await lecturer.remove(announcement);
        expect(
          (await studentA.items(classId)).map((row) => row.id),
          isNot(contains(announcement.id)),
        );
        await expectLater(
          foreign.remove(material),
          throwsA(LearningIssue.forbidden),
        );
      },
    );

    test(
      'submission, revision, grading, deadline and private feedback',
      () async {
        final (clientA, studentA) = await signIn('SA', UserRole.student);
        final (_, studentB) = await signIn('SB', UserRole.student);
        final (_, lecturer) = await signIn('L1', UserRole.lecturer);
        final (_, foreign) = await signIn('L2', UserRole.lecturer);
        final now = lecturer.now();

        final assignment = await lecturer.save(
          item(
            kind: LearningKind.assignment,
            meeting: 4,
            title: 'Tugas analisis',
            body: 'Kerjakan studi kasus',
            now: now,
            deadline: now.add(const Duration(days: 2)),
            maximum: 100,
          ),
          upload: file('brief.pdf', '%PDF-1.4 brief'),
        );
        expect(assignment.kind, LearningKind.assignment);
        expect(assignment.attachment?.name, 'brief.pdf');

        final seen = (await studentA.items(
          classId,
        )).firstWhere((row) => row.id == assignment.id);
        expect(seen.maximum, 100);
        expect(seen.deadline, isNotNull);
        expect(await studentB.items(classId), isEmpty);
        await expectLater(
          studentB.submit(seen, file('asing.pdf', '%PDF-1.4 asing')),
          throwsA(LearningIssue.forbidden),
        );

        await studentA.submit(seen, file('jawaban.pdf', '%PDF-1.4 jawaban'));
        final own = await studentA.submission(seen);
        expect(own, isNotNull);
        expect(own!.score, isNull);
        expect(own.file.name, 'jawaban.pdf');
        expect(own.attachmentId, isNotNull);

        final ownUrl = await studentA.fileUrl(own.attachmentId!);
        final ownDownload = await http.get(Uri.parse(ownUrl!));
        expect(ownDownload.statusCode, 200);
        expect(utf8.decode(ownDownload.bodyBytes), contains('jawaban'));
        final teacherUrl = await lecturer.fileUrl(own.attachmentId!);
        expect((await http.get(Uri.parse(teacherUrl!))).statusCode, 200);
        await expectLater(
          foreign.fileUrl(own.attachmentId!),
          throwsA(LearningIssue.forbidden),
        );

        final roster = await lecturer.roster(seen);
        expect(roster, hasLength(1));
        expect(roster.single.submission?.file.name, 'jawaban.pdf');
        await expectLater(
          foreign.roster(seen),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          foreign.grade(seen, roster.single.id, 80, 'Bukan haknya'),
          throwsA(LearningIssue.forbidden),
        );
        await expectLater(
          lecturer.grade(seen, roster.single.id, 101, 'Lewat batas'),
          throwsA(LearningIssue.invalid),
        );
        await lecturer.grade(seen, roster.single.id, 88.5, 'Bagus sekali');

        final graded = await studentA.submission(seen);
        expect(graded!.score, 88.5);
        expect(graded.feedback, 'Bagus sekali');
        expect(graded.attachmentId, own.attachmentId);
        await expectLater(
          studentA.submit(seen, file('revisi.pdf', '%PDF-1.4 revisi')),
          throwsA(LearningIssue.graded),
        );
        await expectLater(
          lecturer.remove(seen),
          throwsA(LearningIssue.invalid),
        );

        final feedback = await clientA
            .from('notifications')
            .select('payload')
            .eq('event_key', 'feedback')
            .eq('entity_id', assignment.id);
        expect(feedback, isNotEmpty);
        expect(feedback.last['payload']['status'], 'Tugas analisis');

        final late = await lecturer.save(
          item(
            kind: LearningKind.assignment,
            meeting: 5,
            title: 'Tugas terlambat',
            body: 'Batas sudah lewat',
            now: now,
            deadline: now.subtract(const Duration(hours: 1)),
            maximum: 50,
          ),
        );
        final lateSeen = (await studentA.items(
          classId,
        )).firstWhere((row) => row.id == late.id);
        await expectLater(
          studentA.submit(lateSeen, file('telat.pdf', '%PDF-1.4 telat')),
          throwsA(LearningIssue.deadline),
        );

        final removable = await lecturer.save(
          item(
            kind: LearningKind.assignment,
            meeting: 6,
            title: 'Draf tugas',
            body: 'Belum dipublikasikan',
            now: now,
            published: false,
            deadline: now.add(const Duration(days: 1)),
          ),
        );
        await lecturer.remove(removable);
        expect(
          (await lecturer.items(classId)).map((row) => row.id),
          isNot(contains(removable.id)),
        );
      },
    );
  });
}
