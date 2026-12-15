enum LearningKind { material, assignment, announcement }

enum MaterialKind { text, document, link, video }

enum LearningIssue implements Exception { forbidden, invalid, deadline, graded }

typedef LearningFile = ({String name, int size});
typedef LearningClass = ({
  String id,
  String title,
  String code,
  String lecturer,
  int credits,
  String section,
});

class LearningItem {
  const LearningItem({
    required this.id,
    required this.classId,
    required this.kind,
    required this.meeting,
    required this.title,
    required this.body,
    required this.updated,
    this.published = true,
    this.format = MaterialKind.text,
    this.attachment,
    this.url,
    this.deadline,
    this.maximum = 100,
  });
  final String id, classId, title, body;
  final LearningKind kind;
  final int meeting;
  final DateTime updated;
  final bool published;
  final MaterialKind format;
  final LearningFile? attachment;
  final Uri? url;
  final DateTime? deadline;
  final double maximum;
}

class Submission {
  const Submission(
    this.itemId,
    this.enrollmentId,
    this.file,
    this.time, {
    this.score,
    this.feedback,
  });
  final String itemId, enrollmentId;
  final LearningFile file;
  final DateTime time;
  final double? score;
  final String? feedback;
}

typedef SubmissionRow = ({String id, String name, Submission? submission});
