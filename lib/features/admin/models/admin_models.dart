enum AdminIssue implements Exception {
  access,
  invalid,
  duplicate,
  inUse,
  transition,
}

enum MasterKind { faculty, program, year, semester, room, curriculum }

typedef MasterEntry = ({
  MasterKind kind,
  String id,
  String name,
  String? parent,
});
typedef AuditEntry = ({
  String actor,
  String action,
  String entity,
  DateTime time,
  String note,
});
typedef AdminAnnouncement = ({
  String id,
  String title,
  String body,
  String target,
  DateTime time,
});
typedef AdminUser = ({
  String profile,
  String id,
  String name,
  String email,
  String identifier,
  String program,
  bool active,
  bool student,
});
typedef AdminClassInput = ({
  String id,
  String course,
  String semester,
  String section,
  String lecturer,
  String room,
  int day,
  String start,
  String end,
  int capacity,
  bool required,
  String? prerequisite,
});
