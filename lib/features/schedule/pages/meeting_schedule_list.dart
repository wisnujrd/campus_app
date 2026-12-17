import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/meeting_repository.dart';

class MeetingScheduleList extends StatelessWidget {
  const MeetingScheduleList(this.meetings, {super.key});
  final List<PlannedMeeting> meetings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.meetingPreview),
        for (final meeting in meetings)
          AppCard(
            child: ExpansionTile(
              title: Text('${meeting.course} - ${meeting.section}'),
              subtitle: Text(
                '${l.attMeeting} ${meeting.number} · ${DateFormat.yMMMd(l.localeName).format(meeting.date)} · ${meeting.start}–${meeting.end} · ${meeting.room}',
              ),
              children: [
                if (meeting.topic.isNotEmpty)
                  ListTile(
                    title: Text(meeting.topic),
                    subtitle: Text(meeting.description),
                  ),
                TextButton(
                  onPressed: () => context.go(
                    Uri(
                      path: '/attendance',
                      queryParameters: {'meeting': meeting.id},
                    ).toString(),
                  ),
                  child: Text(l.attendance),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
