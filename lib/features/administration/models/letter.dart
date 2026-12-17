enum LetterType { active, internship, scholarship }

enum LetterStatus {
  draft,
  submitted,
  review,
  revision,
  approved,
  rejected,
  issued,
  cancelled,
}

enum LetterIssue implements Exception { access, invalid, transition }

typedef LetterStep = ({LetterStatus status, DateTime time, String note});

class LetterRequest {
  LetterRequest(
    this.id,
    this.studentId,
    this.name,
    this.nim,
    this.program,
    this.type,
    this.purpose,
    this.extra,
    this.attachment,
    this.steps, {
    this.attachmentId,
    this.issuedAttachmentId,
  });
  final String id, studentId, name, nim, program, purpose, extra;
  final LetterType type;
  final ({String name, int size})? attachment;
  final String? attachmentId;
  final String? issuedAttachmentId;
  final List<LetterStep> steps;
  LetterStatus get status => steps.last.status;
}
