import 'dart:typed_data';

enum LearningKind { material, assignment, announcement }

enum MaterialKind { text, document, link, video }

/// Why an e-learning action was refused. [inUse] and [file] come from the
/// server only: the demo store keeps its own rules.
enum LearningIssue implements Exception {
  forbidden,
  invalid,
  deadline,
  graded,

  /// A material students marked studied, or an assignment with submissions.
  inUse,

  /// A file of a type or size the server does not accept.
  file,
}

/// A picked file's name and size, as letters and the demo store keep it.
typedef LearningFile = ({String name, int size});
typedef LearningClass = ({
  String id,
  String title,
  String code,
  String lecturer,
  int credits,
  String section,
});

/// A file on an item or a submission.
///
/// A file picked on this device carries [read] until it is uploaded. A file
/// stored on the server carries its attachment row [id], [bucket] and object
/// [path]. Demo files carry only a name and a size.
class LearningAttachment {
  const LearningAttachment(
    this.name,
    this.size, {
    this.id,
    this.bucket,
    this.path,
    this.type,
    this.read,
  });
  final String name;
  final int size;
  final String? id, bucket, path, type;
  final Future<Uint8List> Function()? read;

  /// Whether this file still has to be uploaded.
  bool get pending => id == null && read != null;
  LearningFile get file => (name: name, size: size);
}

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
  final LearningAttachment? attachment;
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
  final LearningAttachment file;
  final DateTime time;
  final double? score;
  final String? feedback;
}

typedef SubmissionRow = ({String id, String name, Submission? submission});

/// What the signed-in student or lecturer sees in E-Learning: their classes
/// in the active semester and the items they may read.
class LearningBoard {
  const LearningBoard({
    required this.classes,
    required this.items,
    this.studied = const {},
    this.submissions = const {},
    this.rosterSizes = const {},
  });
  final List<LearningClass> classes;
  final List<LearningItem> items;

  /// Materials the student marked studied, by item id.
  final Set<String> studied;

  /// Submissions by assignment id: the student's own, or every submission a
  /// lecturer received.
  final Map<String, List<Submission>> submissions;

  /// Enrolled students by class id, for a lecturer.
  final Map<String, int> rosterSizes;

  List<LearningItem> itemsOf(String classId) =>
      items.where((i) => i.classId == classId).toList();
  LearningItem? item(String id) => items.where((i) => i.id == id).firstOrNull;
  LearningClass? course(String id) =>
      classes.where((c) => c.id == id).firstOrNull;
  bool isStudied(LearningItem item) => studied.contains(item.id);

  /// The student's own submission for [item].
  Submission? submission(LearningItem item) =>
      submissions[item.id]?.firstOrNull;
  List<Submission> received(LearningItem item) =>
      submissions[item.id] ?? const [];

  /// The share of published materials of a class the student studied.
  double progress(String classId) {
    final materials = itemsOf(
      classId,
    ).where((i) => i.kind == LearningKind.material && i.published);
    return materials.isEmpty
        ? 0
        : materials.where(isStudied).length / materials.length;
  }
}
