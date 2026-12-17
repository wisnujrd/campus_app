import 'dart:io';
import 'dart:typed_data';

import 'package:campus_app/features/administration/models/letter.dart';
import 'package:campus_app/features/administration/repositories/supabase_letter_repository.dart';
import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/notifications/models/campus_notice.dart';
import 'package:campus_app/features/notifications/repositories/supabase_notification_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live check of the letter adapter and save_letter against the local stack.
///
/// Skipped in a normal `flutter test`. supabase/tests/letters_local.ps1 creates
/// two temporary students and an admin, passes them in through the
/// environment, runs this file and deletes everything again.
void main() {
  final env = Platform.environment;
  final url = env['KAMPUSONE_LOCAL_URL'];
  final skip = url == null ? 'Run supabase/tests/letters_local.ps1' : false;

  final clients = <SupabaseClient>[];
  Future<(SupabaseClient, String)> signIn(String who) async {
    final client = SupabaseClient(
      url!,
      env['KAMPUSONE_LOCAL_KEY']!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    clients.add(client);
    final response = await client.auth.signInWithPassword(
      email: env['KAMPUSONE_LETTER_${who}_EMAIL']!,
      password: env['KAMPUSONE_LETTER_PASSWORD']!,
    );
    return (client, response.user!.id);
  }

  final sessions = <SupabaseLetterRepository, SupabaseClient>{};
  Future<SupabaseLetterRepository> letters(String who, UserRole role) async {
    final (client, id) = await signIn(who);
    final repository = SupabaseLetterRepository(client, id, role);
    sessions[repository] = client;
    return repository;
  }

  tearDown(() async {
    for (final client in clients) {
      await client.dispose();
    }
    clients.clear();
    sessions.clear();
  });

  group('Surat Supabase lokal', skip: skip, () {
    test('draft, review, revision, issue and the notices it sends', () async {
      final a = await letters('A', UserRole.student);
      final b = await letters('B', UserRole.student);
      final admin = await letters('ADMIN', UserRole.admin);

      expect(await a.studentNumber(), env['KAMPUSONE_LETTER_A_NIM']);
      expect(await a.list(), isEmpty);

      final draft = await a.save(
        LetterType.active,
        '  Beasiswa  ',
        'Kantor beasiswa',
        null,
        upload: LearningAttachment(
          'bukti.pdf',
          15,
          type: 'application/pdf',
          read: () async => Uint8List.fromList('%PDF-1.4 bukti'.codeUnits),
        ),
      );
      expect(draft.status, LetterStatus.draft);
      expect(draft.purpose, 'Beasiswa');
      expect(draft.nim, env['KAMPUSONE_LETTER_A_NIM']);
      expect(draft.name, 'Uji Surat A');
      expect(draft.program, 'Teknik Informatika');
      expect(draft.attachment?.name, 'bukti.pdf');
      expect(draft.attachmentId, isNotNull);
      expect(await a.fileUrl(draft.attachmentId!), isNotNull);
      await expectLater(
        b.fileUrl(draft.attachmentId!),
        throwsA(LetterIssue.access),
      );

      // Another student can neither see nor change it.
      expect(await b.list(), isEmpty);
      await expectLater(
        b.save(LetterType.active, 'Ambil alih', 'X', null, id: draft.id),
        throwsA(LetterIssue.access),
      );
      await expectLater(
        b.transition(draft.id, LetterStatus.cancelled),
        throwsA(LetterIssue.access),
      );
      // The type of a saved request is fixed, and only admins review.
      await expectLater(
        a.save(LetterType.internship, 'Beasiswa', 'Kantor', null, id: draft.id),
        throwsA(LetterIssue.transition),
      );
      await expectLater(
        a.transition(draft.id, LetterStatus.approved),
        throwsA(LetterIssue.transition),
      );

      final submitted = await a.save(
        LetterType.active,
        'Beasiswa 2027',
        'Kantor beasiswa',
        null,
        id: draft.id,
        submit: true,
      );
      expect(submitted.purpose, 'Beasiswa 2027');
      expect(submitted.steps.map((s) => s.status), [
        LetterStatus.draft,
        LetterStatus.submitted,
      ]);
      // A submitted request can no longer be edited.
      await expectLater(
        a.save(LetterType.active, 'Lain', 'Lain', null, id: draft.id),
        throwsA(LetterIssue.transition),
      );

      expect((await admin.list()).map((r) => r.id), contains(draft.id));
      await expectLater(
        admin.transition(draft.id, LetterStatus.issued),
        throwsA(LetterIssue.transition),
      );
      await admin.transition(draft.id, LetterStatus.review);
      await admin.transition(
        draft.id,
        LetterStatus.revision,
        note: 'Lengkapi instansi',
      );
      expect(
        (await a.list()).single.steps.last,
        isA<LetterStep>()
            .having((s) => s.status, 'status', LetterStatus.revision)
            .having((s) => s.note, 'note', 'Lengkapi instansi'),
      );

      await a.save(
        LetterType.active,
        'Beasiswa 2027',
        'Kantor beasiswa pusat',
        null,
        id: draft.id,
        submit: true,
      );
      await admin.transition(draft.id, LetterStatus.review);
      await admin.transition(draft.id, LetterStatus.approved);
      await expectLater(a.document(draft.id), throwsA(LetterIssue.transition));
      await admin.transition(
        draft.id,
        LetterStatus.issued,
        upload: LearningAttachment(
          'surat-terbit.pdf',
          18,
          type: 'application/pdf',
          read: () async =>
              Uint8List.fromList('%PDF-1.4 surat terbit'.codeUnits),
        ),
      );
      expect(await a.document(draft.id), 'SIM/${draft.id}');
      expect(await admin.document(draft.id), 'SIM/${draft.id}');

      final issued = (await a.list()).single;
      expect(issued.status, LetterStatus.issued);
      expect(issued.issuedAttachmentId, isNotNull);
      expect(await a.fileUrl(issued.issuedAttachmentId!), isNotNull);
      expect(issued.extra, 'Kantor beasiswa pusat');
      expect(issued.steps.map((s) => s.status), [
        LetterStatus.draft,
        LetterStatus.submitted,
        LetterStatus.review,
        LetterStatus.revision,
        LetterStatus.submitted,
        LetterStatus.review,
        LetterStatus.approved,
        LetterStatus.issued,
      ]);

      // Each status change reached the student, each submission the admin.
      final notices = await SupabaseNotificationRepository(
        sessions[a]!,
        a.profile,
        UserRole.student,
      ).list();
      final mine = notices.where((n) => n.reference == draft.id).toList();
      expect(mine, hasLength(7));
      expect(mine.every((n) => n.event == NoticeEvent.letter), isTrue);
      expect(mine.first.detail, 'issued');
      final adminNotices = await SupabaseNotificationRepository(
        sessions[admin]!,
        admin.profile,
        UserRole.admin,
      ).list();
      expect(
        adminNotices.where(
          (n) => n.reference == draft.id && n.detail == 'submitted',
        ),
        hasLength(2),
      );
    });

    test('students cancel their own drafts; others cannot write', () async {
      final b = await letters('B', UserRole.student);
      final admin = await letters('ADMIN', UserRole.admin);
      final draft = await b.save(
        LetterType.internship,
        'Magang',
        'PT Contoh',
        null,
      );
      await expectLater(
        admin.save(LetterType.active, 'Admin', 'X', null),
        throwsA(LetterIssue.access),
      );
      await b.transition(draft.id, LetterStatus.cancelled);
      expect((await b.list()).single.status, LetterStatus.cancelled);
      await expectLater(
        b.transition(draft.id, LetterStatus.submitted),
        throwsA(LetterIssue.transition),
      );
      // The server rejects an unknown type even if the app sent one.
      await expectLater(
        sessions[b]!.rpc<String>(
          'save_letter',
          params: {
            'request': null,
            'letter_type': 'transcript',
            'letter_purpose': 'X',
            'letter_extra': 'Y',
          },
        ),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '22023'),
        ),
      );
    });

    test('a client without a session cannot read or write letters', () async {
      final client = SupabaseClient(
        url!,
        env['KAMPUSONE_LOCAL_KEY']!,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      clients.add(client);
      final anonymous = SupabaseLetterRepository(
        client,
        env['KAMPUSONE_LETTER_A_PROFILE']!,
        UserRole.student,
      );
      await expectLater(anonymous.list(), throwsA(anything));
      await expectLater(
        anonymous.save(LetterType.active, 'X', 'Y', null),
        throwsA(anything),
      );
    });
  });
}
