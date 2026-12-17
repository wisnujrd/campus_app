enum NoticeKind { letters, academic, attendance, payment, learning }

enum NoticeEvent {
  letter,
  planSubmitted,
  planDecision,
  adminAnnouncement,
  attendanceOpened,
  attendanceRecorded,
  payment,
  learningPublished,
  learningAssignment,
  learningAnnouncement,
  deadline,
  feedback,
  gradesPublished,
  lecturerAssignment,
}

class CampusNotice {
  CampusNotice(
    this.id,
    this.recipient,
    this.kind,
    this.event,
    this.reference,
    this.route,
    this.time,
    this.detail,
  );
  final String id, recipient, reference, route, detail;
  final DateTime time;
  final NoticeKind kind;
  final NoticeEvent event;
  bool read = false;
}
