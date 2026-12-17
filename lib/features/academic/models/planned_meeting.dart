class PlannedMeeting {
  const PlannedMeeting({
    required this.id,
    required this.classId,
    required this.course,
    required this.section,
    required this.number,
    required this.date,
    required this.start,
    required this.end,
    required this.room,
    required this.topic,
    required this.description,
  });

  final String id,
      classId,
      course,
      section,
      start,
      end,
      room,
      topic,
      description;
  final int number;
  final DateTime date;

  bool canOpen(DateTime now) {
    final jakarta = now.toUtc().add(const Duration(hours: 7));
    return !date.isAfter(
      DateTime.utc(jakarta.year, jakarta.month, jakarta.day),
    );
  }
}
