import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/models/user_role.dart';
import '../../elearning/services/learning_storage.dart';
import '../../elearning/models/learning.dart';
import '../../notifications/models/campus_notice.dart';
import '../models/letter.dart';
import '../services/letter_document.dart';

/// Letter requests: a student's own, or all of them for an admin.
abstract interface class LetterRepository {
  /// Whether a file can be attached to a request.
  bool get attachments;

  /// The signed-in student's number, shown on the request form.
  Future<String> studentNumber();
  Future<List<LetterRequest>> list();
  Future<LetterRequest> save(
    LetterType type,
    String purpose,
    String extra,
    ({String name, int size})? file, {
    String? id,
    bool submit = false,
    LearningAttachment? upload,
  });
  Future<void> transition(
    String id,
    LetterStatus target, {
    String note = '',
    LearningAttachment? upload,
  });
  Future<String?> fileUrl(String attachmentId);
  Future<String> document(String id);
}

/// Purpose and extra text must be present and at most 500 characters.
bool validLetterText(String text) =>
    text.trim().isNotEmpty && text.trim().length <= 500;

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
  bool get attachments => true;
  Student get student =>
      db.students.where((s) => s.profileId == profile).firstOrNull ??
      (throw LetterIssue.access);
  @override
  Future<String> studentNumber() async => student.nim;
  @override
  Future<List<LetterRequest>> list() async => _list();
  List<LetterRequest> _list() => role == UserRole.admin
      ? db.letters.reversed.toList()
      : role == UserRole.student
      ? db.letters
            .where((r) => r.studentId == student.id)
            .toList()
            .reversed
            .toList()
      : [];
  LetterRequest _find(String id) =>
      _list().where((r) => r.id == id).firstOrNull ??
      (throw LetterIssue.access);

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
    if (role != UserRole.student) throw LetterIssue.access;
    if (!validLetterText(purpose) ||
        !validLetterText(extra) ||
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
      file == null && upload == null
          ? null
          : storage.stage(
              file?.name ?? upload!.name,
              file?.size ?? upload?.size ?? 0,
            ),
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
  Future<void> transition(
    String id,
    LetterStatus target, {
    String note = '',
    LearningAttachment? upload,
  }) async {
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
  Future<String> document(String id) async {
    final request = _find(id);
    if (request.status != LetterStatus.issued) throw LetterIssue.transition;
    return documents.number(request);
  }

  @override
  Future<String?> fileUrl(String attachmentId) async => null;
}
