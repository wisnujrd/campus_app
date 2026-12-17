import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../models/attendance.dart';
import '../providers/attendance_providers.dart';
import 'attendance_messages.dart';

class SessionForm extends ConsumerStatefulWidget {
  const SessionForm(
    this.course,
    this.initialMeeting, {
    super.key,
    this.fixedMeeting = false,
  });
  final AttendanceClass course;
  final int initialMeeting;
  final bool fixedMeeting;

  @override
  ConsumerState<SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends ConsumerState<SessionForm> {
  final _minutes = TextEditingController(text: '15');
  final _radius = TextEditingController(text: '100');
  late final _lat = TextEditingController(
    text: ref.read(attendanceDemoProvider) ? '-6.2' : '',
  );
  late final _lon = TextEditingController(
    text: ref.read(attendanceDemoProvider) ? '106.8' : '',
  );
  late int _meeting = widget.initialMeeting;
  bool _busy = false;
  AttendanceIssue? _error;

  @override
  void dispose() {
    for (final c in [_minutes, _radius, _lat, _lon]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final point = await ref.read(deviceLocationProvider).locate();
      if (!mounted) return;
      _lat.text = point.latitude.toStringAsFixed(6);
      _lon.text = point.longitude.toStringAsFixed(6);
    } on AttendanceIssue catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    double parse(TextEditingController c) =>
        double.tryParse(c.text.trim().replaceAll(',', '.')) ?? double.nan;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(attendanceRepositoryProvider)
          .open(
            widget.course.id,
            _meeting,
            int.tryParse(_minutes.text.trim()) ?? 0,
            Coordinates(parse(_lat), parse(_lon)),
            parse(_radius),
          );
      if (!mounted) return;
      ref.invalidate(attendanceReportsProvider);
      Navigator.pop(context);
    } on AttendanceIssue catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(String label, TextEditingController controller) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        enabled: !_busy,
        decoration: InputDecoration(labelText: label),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
      ),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(widget.course.title),
      content: SizedBox(
        width: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.fixedMeeting)
              Text('${l.attMeeting} $_meeting')
            else
              DropdownButtonFormField<int>(
                decoration: InputDecoration(labelText: l.attMeeting),
                initialValue: _meeting,
                items: [
                  for (var i = 1; i <= 16; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: (v) => _meeting = v ?? _meeting,
              ),
            field(l.attMinutes, _minutes),
            field(l.attRadius, _radius),
            const SizedBox(height: 12),
            Text(l.attPoint, style: Theme.of(context).textTheme.bodySmall),
            field(l.attLat, _lat),
            field(l.attLon, _lon),
            TextButton.icon(
              onPressed: _busy ? null : _locate,
              icon: const Icon(Icons.my_location),
              label: Text(l.attUseLocation),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(
                issueText(l, _error!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _busy ? null : _open, child: Text(l.attOpen)),
      ],
    );
  }
}
