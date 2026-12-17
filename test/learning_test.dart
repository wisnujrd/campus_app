import 'package:campus_app/features/elearning/models/learning.dart';
import 'package:campus_app/features/elearning/repositories/learning_repository.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const course = 'cl-if501';
  const file = LearningAttachment('work.pdf', 123);
  late MockDatabase db;
  late MockLearningRepository teacher, student, peer, foreign;
  late DateTime now;
  setUp(() {
    db = MockDatabase();
    now = DateTime.utc(2026, 12, 15);
    MockLearningRepository repo(String id, UserRole role) =>
        MockLearningRepository(db, id, role, () => now, MockLearningStorage());
    teacher = repo('pr-lecturer', UserRole.lecturer);
    foreign = repo('pr-lecturer2', UserRole.lecturer);
    student = repo('pr-student', UserRole.student);
    peer = repo('pr-st2', UserRole.student);
  });
  LearningItem input(
    LearningKind kind, {
    String id = '',
    bool published = true,
    String title = 'Activity',
  }) => LearningItem(
    id: id,
    classId: course,
    kind: kind,
    meeting: 7,
    title: title,
    body: 'Instructions',
    updated: now,
    published: published,
    deadline: now.add(const Duration(hours: 1)),
    maximum: 20,
  );
  test('classes, drafts, progress and access are scoped', () async {
    expect(peer.classes().single.id, course);
    expect(() => peer.items('cl-if502'), throwsA(LearningIssue.forbidden));
    await expectLater(
      foreign.save(input(LearningKind.material)),
      throwsA(LearningIssue.forbidden),
    );
    final draft = await teacher.save(
      input(LearningKind.material, published: false),
    );
    expect(student.items(course), hasLength(1));
    final published = await teacher.save(
      input(LearningKind.material, id: draft.id),
    );
    expect(student.items(course), hasLength(2));
    await student.mark(published);
    await student.mark(published);
    expect(student.progress(course), .5);
    expect(peer.progress(course), 0);
    final board = await student.board();
    expect(board.progress(course), .5);
    expect(board.isStudied(published), isTrue);
    await teacher.remove(published);
    expect(db.learningProgress, isEmpty);
  });
  test('task edits, revision, roster, grade and private feedback', () async {
    final task = await teacher.save(input(LearningKind.assignment));
    final edited = await teacher.save(
      input(LearningKind.assignment, id: task.id, title: 'Updated'),
    );
    expect(student.items(course).last.title, 'Updated');
    expect(
      (await teacher.roster(edited)).every((r) => r.submission == null),
      isTrue,
    );
    await student.submit(edited, file);
    await student.submit(edited, const LearningAttachment('revision.pdf', 50));
    expect(db.submissions, hasLength(1));
    final row = (await teacher.roster(
      edited,
    )).singleWhere((r) => r.submission != null);
    expect(row.submission!.file.name, 'revision.pdf');
    for (final value in [-1.0, 21.0, double.nan, double.infinity]) {
      await expectLater(
        teacher.grade(edited, row.id, value, 'x'),
        throwsA(LearningIssue.invalid),
      );
    }
    await expectLater(
      foreign.grade(edited, row.id, 20, 'x'),
      throwsA(LearningIssue.forbidden),
    );
    await teacher.grade(edited, row.id, 19, 'Good');
    final nextLogin = MockLearningRepository(
      db,
      'pr-student',
      UserRole.student,
      () => now,
      MockLearningStorage(),
    );
    expect(nextLogin.submission(edited)?.feedback, 'Good');
    expect(peer.submission(edited), isNull);
    expect((await teacher.board()).received(edited).single.feedback, 'Good');
    expect((await peer.board()).submission(edited), isNull);
    await expectLater(
      student.submit(edited, file),
      throwsA(LearningIssue.graded),
    );
    await expectLater(teacher.remove(edited), throwsA(LearningIssue.invalid));
    expect(db.finalGrades.any((g) => g.finalScore == 19), isFalse);
  });
  test(
    'invalid file and deadline preserve store, announcements can be edited and removed',
    () async {
      final task = await teacher.save(input(LearningKind.assignment));
      await expectLater(
        student.submit(task, const LearningAttachment('', 0)),
        throwsA(LearningIssue.invalid),
      );
      now = task.deadline!.add(const Duration(seconds: 1));
      await expectLater(
        student.submit(task, file),
        throwsA(LearningIssue.deadline),
      );
      expect(db.submissions, isEmpty);
      final news = await teacher.save(input(LearningKind.announcement));
      final edited = await teacher.save(
        input(
          LearningKind.announcement,
          id: news.id,
          title: 'Class announcement',
        ),
      );
      expect(peer.items(course).last.title, 'Class announcement');
      await teacher.remove(edited);
      expect(peer.items(course).any((i) => i.id == news.id), isFalse);
    },
  );
}
