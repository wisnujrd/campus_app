import 'dart:typed_data';

enum LearningKind { material, assignment, announcement }

enum MaterialKind { text, document, link, video }

enum LearningIssue implements Exception { forbidden, invalid, deadline, graded }

typedef LearningFile = ({String name, int size});

class LearningUpload {
  const LearningUpload({
    required this.name,
    required this.size,
    required this.bytes,
    this.mediaType,
  });
  final String name;
  final int size;
  final Uint8List bytes;
  final String? mediaType;
}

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
    this.attachmentId,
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
  final String? attachmentId;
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
    this.attachmentId,
  });
  final String itemId, enrollmentId;
  final LearningFile file;
  final DateTime time;
  final double? score;
  final String? feedback;
  final String? attachmentId;
}

typedef SubmissionRow = ({String id, String name, Submission? submission});
