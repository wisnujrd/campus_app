import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import 'meeting_preview.dart';

class ClassPlannerPage extends StatefulWidget {
  const ClassPlannerPage({
    super.key,
    required this.options,
    required this.save,
  });
  final Map<String, List<AcademicRow>> options;
  final Future<String> Function(AcademicRow, List<AcademicRow>) save;

  @override
  State<ClassPlannerPage> createState() => _ClassPlannerPageState();
}

class _ClassPlannerPageState extends State<ClassPlannerPage> {
  final _form = GlobalKey<FormState>();
  final AcademicRow _values = {
    'capacity': '30',
    'required': true,
    'weekday': '1',
    'starts_at': '08:00',
    'ends_at': '09:40',
    'meeting_count': '16',
  };
  final _agendas = <AcademicRow>[];
  int _step = 0;
  bool _saving = false;
  String? _error;
  AppLocalizations get l => AppLocalizations.of(context);
  String get _hours => "${_values['starts_at']} - ${_values['ends_at']}";
  String _date(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  int get _count => int.parse(_values['meeting_count'] as String);

  Future<void> _next() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_step == 1) {
      while (_agendas.length < _count) {
        _agendas.add({});
      }
    }
    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await widget.save(_values, _agendas.take(_count).toList());
      if (mounted) {
        setState(() => _saving = false);
        Navigator.pop(context, id);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is PostgrestException
            ? switch (error.message) {
                'schedule_conflict' => l.assignmentConflict,
                'meeting_outside_semester' => l.plannerSemesterError,
                _ when error.code == '23505' => l.plannerDuplicate,
                _ => l.adminError,
              }
            : l.adminError;
      });
    }
  }

  Future<void> _pick(AcademicRow row, String key, DateTime fallback) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(row[key]?.toString() ?? '') ?? fallback,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => row[key] = _date(date));
  }

  Widget _field(
    String key, {
    String? label,
    bool numeric = false,
    bool Function(String)? valid,
  }) => TextFormField(
    key: ValueKey(key),
    initialValue: _values[key]?.toString(),
    decoration: InputDecoration(labelText: label ?? l.academicField(key)),
    keyboardType: numeric ? TextInputType.number : TextInputType.text,
    onChanged: (value) => _values[key] = value.trim(),
    validator: (value) => value == null || value.trim().isEmpty
        ? l.plannerRequired
        : valid != null && !valid(value.trim())
        ? l.meetingInvalid
        : null,
  );

  Widget _lookup(String key) => DropdownButtonFormField<String>(
    initialValue: _values[key] as String?,
    isExpanded: true,
    decoration: InputDecoration(labelText: l.academicField(key)),
    items: [
      for (final row in widget.options[key]!)
        DropdownMenuItem(
          value: row['id'] as String,
          child: Text(
            (row['name'] ?? row['code']).toString(),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (value) => _values[key] = value,
    validator: (value) => value == null ? l.plannerRequired : null,
  );

  String _label(String key) {
    final row = widget.options[key]!.firstWhere(
      (row) => row['id'] == _values[key],
    );
    return (row['name'] ?? row['code']).toString();
  }

  bool _integer(String s, int max) {
    final n = int.tryParse(s);
    return n != null && n >= 1 && n <= max;
  }

  bool _time(String s) =>
      RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(s);

  List<DateTime> get _dates => weeklyMeetings(
    DateTime.parse(_values['starts_on'] as String),
    int.parse(_values['weekday'] as String),
    _count,
  );

  @override
  Widget build(BuildContext context) {
    final steps = [
      l.plannerClass,
      l.schedule,
      l.meetingPreview,
      l.plannerReview,
    ];
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(l.plannerCreate)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                LinearProgressIndicator(value: (_step + 1) / steps.length),
                Expanded(
                  child: Form(
                    key: _form,
                    child: ListView(
                      key: ValueKey(_step),
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          '${_step + 1}/${steps.length}  ${steps[_step]}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 16),
                        for (final item in _sections())
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: item,
                          ),
                        if (_error != null)
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_step > 0)
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                    _step--;
                                    _error = null;
                                  }),
                            child: Text(
                              MaterialLocalizations.of(
                                context,
                              ).backButtonTooltip,
                            ),
                          ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _saving ? null : _next,
                          child: Text(
                            _step == 3 ? l.accountSave : l.plannerContinue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _sections() => switch (_step) {
    0 => [
      _lookup('semester_id'),
      _lookup('course_id'),
      _field('section'),
      _lookup('room_id'),
      _field('capacity', numeric: true, valid: (s) => _integer(s, 2147483647)),
      CheckboxListTile(
        title: Text(l.mandatory),
        value: _values['required'] as bool,
        onChanged: (value) => setState(() => _values['required'] = value),
      ),
    ],
    1 => [
      FormField<String>(
        validator: (_) =>
            _values['starts_on'] == null ? l.plannerRequired : null,
        builder: (field) => InputDecorator(
          decoration: InputDecoration(
            labelText: l.academicField('starts_on'),
            errorText: field.errorText,
          ),
          child: TextButton.icon(
            onPressed: () => _pick(_values, 'starts_on', DateTime.now()),
            icon: const Icon(Icons.calendar_today),
            label: Text(
              _values['starts_on']?.toString() ??
                  MaterialLocalizations.of(context).datePickerHelpText,
            ),
          ),
        ),
      ),
      DropdownButtonFormField<String>(
        initialValue: _values['weekday'] as String,
        decoration: InputDecoration(labelText: l.adminDay),
        items: [
          for (var i = 1; i <= 7; i++)
            DropdownMenuItem(
              value: '$i',
              child: Text(
                DateFormat.EEEE(l.localeName).format(DateTime.utc(2027, 2, i)),
              ),
            ),
        ],
        onChanged: (value) => _values['weekday'] = value,
      ),
      _field('starts_at', valid: _time),
      _field(
        'ends_at',
        valid: (s) =>
            _time(s) && s.compareTo(_values['starts_at'] as String) > 0,
      ),
      _field(
        'meeting_count',
        label: l.meetingCount,
        numeric: true,
        valid: (s) => _integer(s, 52),
      ),
    ],
    2 => [
      Text('$_hours · ${_label('room_id')}'),
      for (final (i, date) in _dates.indexed)
        Card(
          child: ExpansionTile(
            key: PageStorageKey(i),
            title: Text('${l.attMeeting} ${i + 1}'),
            subtitle: Text(
              _agendas[i]['meeting_date']?.toString() ?? _date(date),
            ),
            children: [
              TextButton.icon(
                onPressed: () => _pick(_agendas[i], 'meeting_date', date),
                icon: const Icon(Icons.event),
                label: Text(l.academicField('starts_on')),
              ),
              for (final (key, label, max) in [
                ('topic', l.meetingTopic, 150),
                ('description', l.meetingDescription, 2000),
              ])
                TextFormField(
                  initialValue: _agendas[i][key] as String?,
                  maxLength: max,
                  decoration: InputDecoration(labelText: label),
                  onChanged: (value) => _agendas[i][key] = value,
                ),
            ],
          ),
        ),
    ],
    _ => [
      ListTile(
        title: Text("${_label('course_id')} · ${_values['section']}"),
        subtitle: Text(
          "${_label('semester_id')} · ${_label('room_id')}\n$_hours · ${l.meetingCount} $_count",
        ),
      ),
      for (final (i, date) in _dates.indexed)
        ListTile(
          title: Text(
            '${l.attMeeting} ${i + 1} · ${_agendas[i]['meeting_date'] ?? _date(date)}',
          ),
          subtitle: Text(_agendas[i]['topic']?.toString() ?? ''),
        ),
      Text(l.plannerAfterSave),
    ],
  };
}
