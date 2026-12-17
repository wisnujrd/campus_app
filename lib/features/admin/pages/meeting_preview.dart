import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../academic/repositories/supabase_academic_repository.dart';

List<DateTime> weeklyMeetings(DateTime start, int weekday, int count) {
  final offset = (weekday - start.weekday + 7) % 7;
  return [
    for (var i = 0; i < count; i++)
      DateTime.utc(start.year, start.month, start.day + offset + 7 * i),
  ];
}

Future<List<AcademicRow>?> previewMeetings(
  BuildContext context,
  List<DateTime> dates,
  String time,
) {
  final l = AppLocalizations.of(context);
  final agendas = [for (final _ in dates) <String, dynamic>{}];
  return showDialog<List<AcademicRow>>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l.meetingPreview),
      content: SizedBox(
        width: 480,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: dates.length,
          itemBuilder: (context, i) => ExpansionTile(
            title: Text('${l.attMeeting} ${i + 1}'),
            subtitle: Text(
              '${DateFormat.yMMMd(l.localeName).format(dates[i])} $time',
            ),
            children: [
              for (final field in ['topic', 'description'])
                TextFormField(
                  initialValue: agendas[i][field] as String?,
                  decoration: InputDecoration(
                    labelText: field == 'topic'
                        ? l.meetingTopic
                        : l.meetingDescription,
                  ),
                  maxLength: field == 'topic' ? 150 : 2000,
                  onChanged: (value) => agendas[i][field] = value,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, agendas),
          child: Text(l.accountSave),
        ),
      ],
    ),
  );
}
