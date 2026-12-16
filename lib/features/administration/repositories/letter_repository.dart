import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import '../../elearning/services/learning_storage.dart';
import '../../notifications/models/campus_notice.dart';
import '../models/letter.dart';
import '../services/letter_document.dart';

abstract interface class LetterRepository {
  Student get student;
  List<LetterRequest> list();
  LetterRequest save(
    LetterType type,
    String purpose,
    String extra,
    ({String name, int size})? file, {
    String? id,
    bool submit = false,
  });
  void transition(String id, LetterStatus target, {String note = ''});
  String document(String id);
}

class MockLetterRepository implements LetterRepository {
  MockLetterRepository(
    this.db,
    this.profile,
    this.clock,
    this.storage,
    this.documents,
  );
  final MockDatabase db;
  final String profile;
  final DateTime Function() clock;
  final LearningStorage storage;
  final LetterDocumentService documents;
  UserRole? get role => db.userRoles[profile];
  @override
  Student get student =>
      db.students.where((s) => s.profileId == profile).firstOrNull ??
      (throw LetterIssue.access);
  @override
  List<LetterRequest> list() => role == UserRole.admin
      ? db.letters.reversed.toList()
      : role == UserRole.student
      ? db.letters
            .where((r) => r.studentId == student.id)
            .toList()
            .reversed
            .toList()
      : [];
  LetterRequest _find(String id) =>
      list().where((r) => r.id == id).firstOrNull ?? (throw LetterIssue.access);

  @override
  LetterRequest save(
    LetterType type,
    String purpose,
    String extra,
    ({String name, int size})? file, {
    String? id,
    bool submit = false,
  }) {
    if (role != UserRole.student) throw LetterIssue.access;
    if (purpose.trim().isEmpty ||
        extra.trim().isEmpty ||
        purpose.length > 500 ||
        extra.length > 500) {
      throw LetterIssue.invalid;
    }
    final old = id == null ? null : _find(id);
    if (old != null &&
        ![LetterStatus.draft, LetterStatus.revision].contains(old.status)) {
      throw LetterIssue.transition;
    }
    final now = clock();
    final next = LetterRequest(
      old?.id ?? 'REQ-${db.letters.length + 1}',
      student.id,
      db.profiles.singleWhere((p) => p.id == profile).fullName,
      student.nim,
      db.programNameOf(student.studyProgramId) ?? student.studyProgramId,
      type,
      purpose.trim(),
      extra.trim(),
      file == null ? null : storage.stage(file.name, file.size),
      List.unmodifiable([
        ...?old?.steps,
        if (old == null) (status: LetterStatus.draft, time: now, note: ''),
        if (submit) (status: LetterStatus.submitted, time: now, note: ''),
      ]),
    );
    _store(old, next, emit: submit);
    return next;
  }

  @override
  void transition(String id, LetterStatus target, {String note = ''}) {
    final old = _find(id);
    final allowed = role == UserRole.admin
        ? switch (old.status) {
            LetterStatus.submitted => [LetterStatus.review],
            LetterStatus.review => [
              LetterStatus.revision,
              LetterStatus.approved,
              LetterStatus.rejected,
            ],
            LetterStatus.approved => [LetterStatus.issued],
            _ => <LetterStatus>[],
          }
        : switch (old.status) {
            LetterStatus.draft ||
            LetterStatus.submitted ||
            LetterStatus.revision => [LetterStatus.cancelled],
            _ => <LetterStatus>[],
          };
    if (!allowed.contains(target)) throw LetterIssue.transition;
    if ((target == LetterStatus.rejected || target == LetterStatus.revision) &&
        note.trim().isEmpty) {
      throw LetterIssue.invalid;
    }
    final next = LetterRequest(
      old.id,
      old.studentId,
      old.name,
      old.nim,
      old.program,
      old.type,
      old.purpose,
      old.extra,
      old.attachment,
      List.unmodifiable([
        ...old.steps,
        (status: target, time: clock(), note: note.trim()),
      ]),
    );
    _store(old, next, emit: true);
    if (role == UserRole.admin) {
      db.adminAudit.add((
        actor: profile,
        action: 'letter.${target.name}',
        entity: id,
        time: next.steps.last.time,
        note: note.trim(),
      ));
    }
  }

  void _store(LetterRequest? old, LetterRequest next, {required bool emit}) {
    if (old == null) {
      db.letters.add(next);
    } else {
      db.letters[db.letters.indexOf(old)] = next;
    }
    if (emit) {
      if (next.status == LetterStatus.submitted) {
        for (final admin in db.userRoles.entries.where(
          (e) => e.value == UserRole.admin,
        )) {
          db.notify(
            admin.key,
            NoticeKind.letters,
            NoticeEvent.letter,
            next.id,
            '/administration',
            next.status.name,
            next.steps.last.time,
            version: '${next.steps.length}',
          );
        }
      }
      final owner = db.students
          .singleWhere((s) => s.id == next.studentId)
          .profileId;
      db.notify(
        owner,
        NoticeKind.letters,
        NoticeEvent.letter,
        next.id,
        '/administration',
        next.status.name,
        next.steps.last.time,
        version: '${next.steps.length}',
      );
    }
  }

  @override
  String document(String id) {
    final request = _find(id);
    if (request.status != LetterStatus.issued) throw LetterIssue.transition;
    return documents.number(request);
  }
}
