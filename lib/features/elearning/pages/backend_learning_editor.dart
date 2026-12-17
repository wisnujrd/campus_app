import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../repositories/supabase_learning_repository.dart';

const learningFileLimit = 10 * 1024 * 1024;
const learningFileTypes = XTypeGroup(
  label: 'Learning files',
  extensions: [
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'txt',
    'zip',
    'docx',
    'pptx',
    'xlsx',
  ],
);

String backendLearningError(AppLocalizations l, Object error) {
  final message = switch (error) {
    PostgrestException(:final message) => message,
    FunctionException(:final details) when details is Map => details['error'],
    _ => null,
  };
  return switch (message) {
    'assignment_closed' => l.learnLate,
    'submission_graded' => l.learnGraded,
    'learning_assignment_locked' => l.learnLockedAssignment,
    'learning_file_invalid' => l.learnFileLimit,
    'learning_forbidden' || 'learning_file_scope' => l.unauthorized,
    'learning_invalid' || 'learning_meeting_scope' => l.learnInvalidFields,
    'learning_file_unavailable' || 'learning_file_missing' => l.learnFileFailed,
    _ => l.learnBackendError,
  };
}

class BackendLearningEditor extends StatefulWidget {
  const BackendLearningEditor({
    super.key,
    required this.repository,
    required this.classId,
    required this.category,
    required this.meetings,
    this.item,
  });

  final BackendLearningRepository repository;
  final String classId, category;
  final List<AcademicRow> meetings;
  final AcademicRow? item;

  @override
  State<BackendLearningEditor> createState() => _BackendLearningEditorState();
}

class _BackendLearningEditorState extends State<BackendLearningEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(
    text: widget.item?['title'] as String?,
  );
  late final _body = TextEditingController(
    text:
        (widget.item?['description'] ??
                widget.item?['instructions'] ??
                widget.item?['body'])
            as String?,
  );
  late final _link = TextEditingController(
    text: widget.item?['external_url'] as String?,
  );
  late final _max = TextEditingController(
    text: widget.item?['max_score']?.toString() ?? '100',
  );
  late String _format = widget.item?['kind'] as String? ?? 'text';
  late String? _meeting = widget.item?['meeting_id'] as String?;
  late DateTime? _due = DateTime.tryParse(
    widget.item?['due_at']?.toString() ?? '',
  )?.toLocal();
  late AcademicRow? _file = widget.item?['file'] as AcademicRow?;
  XFile? _selected;
  int? _size;
  bool _busy = false;
  String? _error;
  bool get _material => widget.category == 'material';
  bool get _task => widget.category == 'assignment';
  bool get _published => widget.item?['published_at'] != null;

  @override
  void dispose() {
    for (final controller in [_title, _body, _link, _max]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _choose() async {
    final l = AppLocalizations.of(context);
    try {
      final input = await openFile(acceptedTypeGroups: [learningFileTypes]);
      if (!mounted || input == null) return;
      final bytes = await input.length();
      if (!mounted) return;
      setState(() {
        _error = bytes == 0 || bytes > learningFileLimit
            ? l.learnFileLimit
            : null;
        if (_error == null) {
          _selected = input;
          _size = bytes;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = l.learnFileFailed);
    }
  }

  Future<void> _deadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due ?? now),
    );
    if (time == null || !mounted) return;
    setState(
      () => _due = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save(String action) async {
    if (_busy || !_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final maximum = double.tryParse(_max.text);
    final link = Uri.tryParse(_link.text.trim());
    if ((_task &&
            (_due == null ||
                maximum == null ||
                !maximum.isFinite ||
                maximum <= 0 ||
                maximum > 999999)) ||
        (_material &&
            ['link', 'video'].contains(_format) &&
            (link == null ||
                !['http', 'https'].contains(link.scheme) ||
                link.host.isEmpty)) ||
        (_material &&
            _format == 'document' &&
            _file == null &&
            _selected == null)) {
      setState(() => _error = l.learnInvalidFields);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final selected = _selected;
      if (selected != null) {
        final bytes = await selected.readAsBytes();
        if (bytes.isEmpty || bytes.length > learningFileLimit) {
          setState(() => _error = l.learnFileLimit);
          return;
        }
        _file = await widget.repository.upload(
          widget.classId,
          widget.category,
          selected.name,
          bytes,
        );
        _selected = null;
      }
      await widget.repository.save(
        widget.classId,
        widget.category,
        widget.item?['id'] as String?,
        {
          'title': _title.text.trim(),
          'body': _body.text.trim(),
          'publication': action,
          if (_material) ...{
            'format': _format,
            'meeting_id': _meeting,
            'url': _link.text.trim(),
          },
          if (_task) ...{
            'max_score': maximum,
            'due_at': _due!.toUtc().toIso8601String(),
          },
          if (_task || _material) 'attachment_id': _file?['id'],
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = backendLearningError(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.item == null ? l.learnAdd : l.learnEdit),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextFormField(
                    controller: _title,
                    enabled: !_busy,
                    maxLength: 150,
                    decoration: InputDecoration(labelText: l.learnTitle),
                    validator: (value) => value?.trim().isNotEmpty == true
                        ? null
                        : l.plannerRequired,
                  ),
                  TextFormField(
                    controller: _body,
                    enabled: !_busy,
                    maxLength: 12000,
                    minLines: 3,
                    maxLines: 7,
                    decoration: InputDecoration(labelText: l.learnBody),
                    validator: (value) => value?.trim().isNotEmpty == true
                        ? null
                        : l.plannerRequired,
                  ),
                  if (_material) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _meeting,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l.learnMeeting),
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(l.learnGeneral),
                        ),
                        for (final meeting in widget.meetings)
                          DropdownMenuItem(
                            value: meeting['id'] as String,
                            child: Text(
                              "${l.learnMeeting} ${meeting['number']} · ${meeting['topic']}",
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _meeting = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _format,
                      items: [
                        for (final (key, label) in [
                          ('text', l.learnText),
                          ('document', l.learnDocument),
                          ('link', l.learnLink),
                          ('video', l.learnVideo),
                        ])
                          DropdownMenuItem(value: key, child: Text(label)),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _format = value!),
                    ),
                    if (['link', 'video'].contains(_format))
                      TextFormField(
                        controller: _link,
                        enabled: !_busy,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(labelText: l.learnLink),
                      ),
                  ],
                  if (_task) ...[
                    TextFormField(
                      controller: _max,
                      enabled: !_busy,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(labelText: l.learnMaximum),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event),
                      title: Text(l.learnDeadline),
                      subtitle: _due == null
                          ? null
                          : Text(
                              DateFormat.yMMMd(
                                l.localeName,
                              ).add_Hm().format(_due!),
                            ),
                      onTap: _busy ? null : _deadline,
                    ),
                  ],
                  if (_material || _task) ...[
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _selected?.name ??
                            _file?['name']?.toString() ??
                            l.learnAttachment,
                      ),
                      subtitle: Text(
                        _size == null && _file == null
                            ? l.learnFileLimit
                            : "${_selected == null ? (_file?['size']) : _size} B",
                      ),
                      trailing: IconButton(
                        onPressed: _busy ? null : _choose,
                        tooltip: l.learnAttachment,
                        icon: const Icon(Icons.attach_file),
                      ),
                    ),
                  ],
                  if (_busy) ...[
                    const LinearProgressIndicator(),
                    Text(l.learnSaving),
                  ],
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _busy ? null : () => _save('keep'),
                        child: Text(_published ? l.accountSave : l.learnDraft),
                      ),
                      if (!_published)
                        FilledButton(
                          onPressed: _busy ? null : () => _save('publish'),
                          child: Text(l.learnPublish),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
