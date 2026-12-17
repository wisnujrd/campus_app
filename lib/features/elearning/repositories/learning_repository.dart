import '../../notifications/models/campus_notice.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/user_role.dart';
import '../models/learning.dart';
import '../services/learning_storage.dart';

/// E-learning for the signed-in student or lecturer.
///
/// Pages load a [LearningBoard] and reload it after each action. A refused
/// action throws a [LearningIssue].
abstract interface class LearningRepository {
  bool get teacher;

  /// Checks and describes files picked for this repository.
  LearningStorage get storage;

  /// Whether files are demo metadata only, with nothing to download.
  bool get simulated;
  DateTime now();
  Future<LearningBoard> board();
  Future<List<SubmissionRow>> roster(LearningItem item);
  Future<void> mark(LearningItem item);
  Future<LearningItem> save(LearningItem item);
  Future<void> remove(LearningItem item);
  Future<void> submit(LearningItem item, LearningAttachment file);
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  );

  /// A short-lived download link for [file], or null when files are demo
  /// metadata only.
  Future<Uri?> download(LearningAttachment file);
}

class MockLearningRepository implements LearningRepository {
  MockLearningRepository(
    this.db,
    this.profile,
    this.role,
    this.clock,
    this.storage, {
    this.changed,
  });
  final MockDatabase db;
  final String profile;
  final UserRole role;
  final DateTime Function() clock;
  @override
  DateTime now() => clock();
  @override
  final LearningStorage storage;
  final void Function()? changed;
  @override
  bool get teacher => role == UserRole.lecturer;
  @override
  bool get simulated => true;

  String? _enrollment(String id) {
    if (role != UserRole.student) return null;
    final student = db.students
        .where((s) => s.profileId == profile)
        .firstOrNull;
    return db
        .roster(id)
        .where((e) {
          final item = db.studyPlanItems.singleWhere(
            (i) => i.id == e.studyPlanItemId,
          );
          return db.studyPlans.any(
            (p) => p.id == item.studyPlanId && p.studentId == student?.id,
          );
        })
        .firstOrNull
        ?.id;
  }

  bool _teaches(String id) =>
      teacher &&
      db.classLecturers.any(
        (row) =>
            row.classId == id &&
            db.lecturers.any(
              (l) => l.id == row.lecturerId && l.profileId == profile,
            ),
      );
  void _require(String id, {bool writing = false}) {
    if (!db.classes.any((c) => c.id == id) ||
        !(_teaches(id) || !writing && _enrollment(id) != null)) {
      throw LearningIssue.forbidden;
    }
  }

  List<LearningClass> classes() => [
    for (final c in db.classes)
      if (c.semesterId == db.currentSemesterId &&
          (_teaches(c.id) || _enrollment(c.id) != null))
        (
          id: c.id,
          title: db.courses.singleWhere((r) => r.id == c.courseId).name,
          code: db.courses.singleWhere((r) => r.id == c.courseId).code,
          lecturer: db.classInfo[c.id]?.lecturer ?? '',
          credits: db.courses.singleWhere((r) => r.id == c.courseId).credits,
          section: c.classCode,
        ),
  ];
  List<LearningItem> items(String classId) {
    _require(classId);
    return db.learningItems
        .where(
          (i) => i.classId == classId && (_teaches(classId) || i.published),
        )
        .toList();
  }

  LearningItem _current(LearningItem item, {bool writing = false}) {
    _require(item.classId, writing: writing);
    return items(item.classId).where((i) => i.id == item.id).firstOrNull ??
        (throw LearningIssue.forbidden);
  }

  double progress(String classId) {
    final materials = items(
      classId,
    ).where((i) => i.kind == LearningKind.material);
    return materials.isEmpty
        ? 0
        : materials.where(studied).length / materials.length;
  }

  bool studied(LearningItem item) => db.learningProgress.contains((
    item: _current(item).id,
    enrollment: _enrollment(item.classId),
  ));
  @override
  Future<LearningBoard> board() async {
    final list = classes();
    final all = [for (final c in list) ...items(c.id)];
    return LearningBoard(
      classes: list,
      items: all,
      studied: {
        if (!teacher)
          for (final i in all)
            if (i.kind == LearningKind.material && studied(i)) i.id,
      },
      submissions: {
        for (final i in all)
          if (i.kind == LearningKind.assignment)
            i.id: teacher
                ? _roster(
                    i,
                  ).map((r) => r.submission).whereType<Submission>().toList()
                : [?submission(i)],
      },
      rosterSizes: {
        if (teacher)
          for (final c in list) c.id: db.roster(c.id).length,
      },
    );
  }

  @override
  Future<Uri?> download(LearningAttachment file) async => null;

  LearningAttachment _stage(LearningAttachment file) {
    final staged = storage.stage(file.name, file.size);
    return LearningAttachment(staged.name, staged.size);
  }

  @override
  Future<void> mark(LearningItem item) async {
    final current = _current(item);
    final enrollment = _enrollment(item.classId);
    if (enrollment == null || current.kind != LearningKind.material) {
      throw LearningIssue.forbidden;
    }
    db.learningProgress.add((item: current.id, enrollment: enrollment));
    changed?.call();
  }

  @override
  Future<LearningItem> save(LearningItem item) async {
    _require(item.classId, writing: true);
    final old = item.id.isEmpty ? null : _current(item, writing: true);
    if (item.title.trim().isEmpty ||
        item.body.trim().isEmpty ||
        item.meeting < 1 ||
        item.meeting > 16 ||
        old != null && old.kind != item.kind ||
        item.url != null &&
            (!['http', 'https'].contains(item.url!.scheme) ||
                item.url!.host.isEmpty) ||
        item.kind == LearningKind.material &&
            (item.format == MaterialKind.link ||
                item.format == MaterialKind.video) &&
            item.url == null ||
        item.kind == LearningKind.assignment &&
            (item.deadline == null ||
                !item.maximum.isFinite ||
                item.maximum <= 0)) {
      throw LearningIssue.invalid;
    }
    if (old != null &&
        db.submissions.any(
          (s) =>
              s.itemId == old.id && s.score != null && s.score! > item.maximum,
        )) {
      throw LearningIssue.invalid;
    }
    final file = item.attachment;
    final saved = LearningItem(
      id: old?.id ?? 'learning-${++db.learningSequence}',
      classId: item.classId,
      kind: item.kind,
      meeting: item.meeting,
      title: item.title.trim(),
      body: item.body.trim(),
      updated: now(),
      format: item.format,
      published: item.published,
      attachment: file == null ? null : _stage(file),
      url: item.url,
      deadline: item.deadline,
      maximum: item.maximum,
    );
    if (old != null) db.learningItems.remove(old);
    db.learningItems.add(saved);
    if (saved.published && (old == null || !old.published)) {
      for (final recipient in db.classRecipients(saved.classId)) {
        db.notify(
          recipient,
          NoticeKind.learning,
          NoticeEvent.learningPublished,
          saved.id,
          '/elearning',
          saved.title,
          saved.updated,
        );
      }
    }
    changed?.call();
    return saved;
  }

  @override
  Future<void> remove(LearningItem item) async {
    final current = _current(item, writing: true);
    if (db.submissions.any((s) => s.itemId == current.id)) {
      throw LearningIssue.invalid;
    }
    db.learningItems.remove(current);
    db.learningProgress.removeWhere((p) => p.item == current.id);
    changed?.call();
  }

  Submission? _submission(String item, String enrollment) => db.submissions
      .where((s) => s.itemId == item && s.enrollmentId == enrollment)
      .firstOrNull;
  Submission? submission(LearningItem item) {
    final current = _current(item);
    return _submission(
      current.id,
      _enrollment(item.classId) ?? (throw LearningIssue.forbidden),
    );
  }

  @override
  Future<void> submit(LearningItem item, LearningAttachment file) async {
    final current = _current(item);
    final enrollment =
        _enrollment(item.classId) ?? (throw LearningIssue.forbidden);
    if (current.kind != LearningKind.assignment) throw LearningIssue.invalid;
    final time = now();
    if (time.isAfter(current.deadline!)) throw LearningIssue.deadline;
    final old = _submission(current.id, enrollment);
    if (old?.score != null) throw LearningIssue.graded;
    final valid = _stage(file);
    if (old != null) db.submissions.remove(old);
    db.submissions.add(Submission(current.id, enrollment, valid, time));
    changed?.call();
  }

  @override
  Future<List<SubmissionRow>> roster(LearningItem item) async => _roster(item);

  List<SubmissionRow> _roster(LearningItem item) {
    final current = _current(item, writing: true);
    if (current.kind != LearningKind.assignment) throw LearningIssue.invalid;
    return db.roster(current.classId).map((e) {
      final choice = db.studyPlanItems.singleWhere(
        (i) => i.id == e.studyPlanItemId,
      );
      final plan = db.studyPlans.singleWhere((p) => p.id == choice.studyPlanId);
      final student = db.students.singleWhere((s) => s.id == plan.studentId);
      final name = db.profiles
          .singleWhere((p) => p.id == student.profileId)
          .fullName;
      return (id: e.id, name: name, submission: _submission(current.id, e.id));
    }).toList();
  }

  @override
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  ) async {
    final current = _current(item, writing: true);
    final row = _roster(current).where((r) => r.id == enrollment).firstOrNull;
    final old = row?.submission;
    if (old == null ||
        !value.isFinite ||
        value < 0 ||
        value > current.maximum) {
      throw LearningIssue.invalid;
    }
    db.submissions[db.submissions.indexOf(old)] = Submission(
      old.itemId,
      old.enrollmentId,
      old.file,
      old.time,
      score: value,
      feedback: feedback.trim(),
    );
    db.notify(
      db.enrollmentProfile(enrollment),
      NoticeKind.learning,
      NoticeEvent.feedback,
      current.id,
      '/elearning',
      current.title,
      now(),
    );
    changed?.call();
  }
}
