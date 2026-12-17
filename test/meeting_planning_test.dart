import 'package:campus_app/features/academic/models/planned_meeting.dart';
import 'package:campus_app/features/admin/pages/meeting_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'weekly preview advances to the chosen weekday across month boundaries',
    () {
      expect(weeklyMeetings(DateTime.utc(2027, 2, 2), 1, 4), [
        DateTime.utc(2027, 2, 8),
        DateTime.utc(2027, 2, 15),
        DateTime.utc(2027, 2, 22),
        DateTime.utc(2027, 3, 1),
      ]);
      expect(
        weeklyMeetings(DateTime.utc(2027, 2, 1), 1, 1).single,
        DateTime.utc(2027, 2, 1),
      );
    },
  );

  test('attendance eligibility uses Jakarta midnight', () {
    final meeting = PlannedMeeting(
      id: 'meeting',
      classId: 'class',
      course: 'Course',
      section: 'A',
      number: 8,
      date: DateTime.utc(2027, 2, 8),
      start: '10:00',
      end: '11:00',
      room: 'R1',
      topic: '',
      description: '',
    );
    expect(meeting.canOpen(DateTime.utc(2027, 2, 7, 16, 59)), isFalse);
    expect(meeting.canOpen(DateTime.utc(2027, 2, 7, 17)), isTrue);
  });
}
