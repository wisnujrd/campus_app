import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../repositories/supabase_learning_repository.dart';
import 'backend_learning_editor.dart';

List<AcademicRow> _rows(Object? value) =>
    (value as List? ?? const []).cast<AcademicRow>();
String _date(AppLocalizations l, Object? value) {
  final time = DateTime.tryParse(value?.toString() ?? '');
  return time == null
      ? ''
      : DateFormat.yMMMd(l.localeName).add_Hm().format(time.toLocal());
}

class BackendLearningPage extends ConsumerStatefulWidget {
  const BackendLearningPage({super.key, this.initialClass, this.reference});
  final String? initialClass, reference;

  @override
  ConsumerState<BackendLearningPage> createState() =>
      _BackendLearningPageState();
}

class _BackendLearningPageState extends ConsumerState<BackendLearningPage> {
  late String? _selected = widget.initialClass;

  @override
  void didUpdateWidget(covariant BackendLearningPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialClass != widget.initialClass ||
        oldWidget.reference != widget.reference) {
      _selected = widget.initialClass;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final teacher = ref.watch(sessionProvider) == UserRole.lecturer;
    return ref
        .watch(backendLearningClassesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(backendLearningClassesProvider),
              child: Text(l.accountRefresh),
            ),
          ),
          data: (classes) {
            final active = classes
                .where((c) => c['id'] == _selected)
                .firstOrNull;
            if (active != null) {
              return _ClassLearning(
                key: ValueKey((active['id'], widget.reference)),
                course: active,
                teacher: teacher,
                reference: widget.reference,
                back: () => setState(() => _selected = null),
              );
            }
            return CampusPage(
              title: l.elearning,
              children: [
                if (classes.isEmpty) Text(l.learnNoClasses),
                for (final c in classes)
                  AppCard(
                    child: ListTile(
                      title: Text(
                        "${c['code']} · ${c['title']} ${c['section']}",
                      ),
                      subtitle: Text(
                        [
                          "${l.learnMaterial} ${c['materials']} · ${l.learnTask} ${c['assignments']}",
                          if (teacher)
                            "${l.learnToGrade}: ${c['pending']}"
                          else
                            "${l.learnProgress}: ${c['completed']}/${c['materials']}",
                          if (!teacher && c['next_deadline'] != null)
                            "${l.learnDeadline}: ${_date(l, c['next_deadline'])}",
                          if (c['latest_material'] != null)
                            "${l.learnMaterial}: ${c['latest_material']}",
                          if (c['latest_announcement'] != null)
                            "${l.learnAnnouncement}: ${c['latest_announcement']}",
                        ].join('\n'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          setState(() => _selected = c['id'] as String),
                    ),
                  ),
              ],
            );
          },
        );
  }
}

class _ClassLearning extends ConsumerStatefulWidget {
  const _ClassLearning({
    super.key,
    required this.course,
    required this.teacher,
    required this.back,
    this.reference,
  });
  final AcademicRow course;
  final bool teacher;
  final VoidCallback back;
  final String? reference;

  @override
  ConsumerState<_ClassLearning> createState() => _ClassLearningState();
}

class _ClassLearningState extends ConsumerState<_ClassLearning> {
  bool _busy = false;
  String get id => widget.course['id'] as String;
  AppLocalizations get l => AppLocalizations.of(context);

  void _refresh() {
    ref.invalidate(backendLearningDetailProvider(id));
    ref.invalidate(backendLearningClassesProvider);
  }

  Future<void> _action(
    Future<void> Function(BackendLearningRepository) run, {
    bool refresh = true,
  }) async {
    if (_busy) return;
    final repo = ref.read(backendLearningRepositoryProvider);
    setState(() => _busy = true);
    try {
      await run(repo);
      if (mounted && refresh) _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(backendLearningError(l, error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(
    String category,
    List<AcademicRow> meetings, [
    AcademicRow? item,
  ]) async {
    final repo = ref.read(backendLearningRepositoryProvider);
    final changed = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) => BackendLearningEditor(
          repository: repo,
          classId: id,
          category: category,
          meetings: meetings,
          item: item,
        ),
      ),
    );
    if (mounted && changed == true) _refresh();
  }

  Future<void> _withdraw(String category, AcademicRow item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l.learnWithdraw),
        content: Text(l.learnWithdrawHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.learnWithdraw),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await _action(
        (repo) => repo.save(id, category, item['id'] as String, {
          'title': item['title'],
          'body': item['description'] ?? item['instructions'] ?? item['body'],
          'publication': 'withdraw',
          'meeting_id': item['meeting_id'],
          'format': item['kind'],
          'url': item['external_url'],
          'attachment_id': item['attachment_id'],
          'due_at': item['due_at'],
          'max_score': item['max_score'],
        }),
      );
    }
  }

  Widget _file(Object? data) {
    if (data is! Map) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.download_outlined),
      title: Text(data['name'].toString()),
      subtitle: Text("${data['size']} B"),
      onTap: _busy
          ? null
          : () => _action((repo) async {
              final uri = await repo.download(data['id'] as String);
              if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                throw StateError('Download failed');
              }
            }, refresh: false),
    );
  }

  List<AcademicRow> _prioritize(List<AcademicRow> rows) {
    final refId = widget.reference;
    if (refId == null) return rows;
    return [
      ...rows.where((row) => row['id'] == refId),
      ...rows.where((row) => row['id'] != refId),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = this.l;
    return Column(
      children: [
        ListTile(
          leading: IconButton(
            onPressed: _busy ? null : widget.back,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            "${widget.course['title']} · ${widget.course['section']}",
          ),
          trailing: IconButton(
            onPressed: _busy ? null : _refresh,
            tooltip: l.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        Expanded(
          child: ref
              .watch(backendLearningDetailProvider(id))
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: _refresh,
                    child: Text(l.accountRefresh),
                  ),
                ),
                data: (detail) {
                  final meetings = _rows(detail['meetings']);
                  final materials = _prioritize(_rows(detail['materials']));
                  final assignments = _prioritize(_rows(detail['assignments']));
                  final announcements = _prioritize(
                    _rows(detail['announcements']),
                  );
                  final refId = widget.reference;
                  final initial =
                      refId == null || materials.any((m) => m['id'] == refId)
                      ? 0
                      : assignments.any((a) => a['id'] == refId)
                      ? 1
                      : 2;
                  return DefaultTabController(
                    length: 3,
                    initialIndex: initial,
                    child: Column(
                      children: [
                        TabBar(
                          isScrollable: true,
                          tabs: [
                            Tab(text: l.learnMaterial),
                            Tab(text: l.learnTask),
                            Tab(text: l.learnAnnouncement),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _tab(
                                'material',
                                l.learnMaterial,
                                materials,
                                meetings,
                                detail,
                              ),
                              _tab(
                                'assignment',
                                l.learnTask,
                                assignments,
                                meetings,
                                detail,
                              ),
                              _tab(
                                'announcement',
                                l.learnAnnouncement,
                                announcements,
                                meetings,
                                detail,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
        ),
      ],
    );
  }

  Widget _tab(
    String category,
    String label,
    List<AcademicRow> items,
    List<AcademicRow> meetings,
    AcademicRow detail,
  ) {
    final l = this.l;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.teacher)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _busy ? null : () => _edit(category, meetings),
              icon: const Icon(Icons.add),
              label: Text('${l.learnAdd} · $label'),
            ),
          ),
        if (category == 'material' && meetings.isNotEmpty)
          ExpansionTile(
            title: Text(l.learnPlan),
            children: [
              for (final meeting in meetings)
                ListTile(
                  title: Text(
                    "${l.learnMeeting} ${meeting['number']} · ${meeting['topic']}",
                  ),
                  subtitle: Text(
                    "${meeting['meeting_date'] ?? l.attUnplanned}\n${meeting['description']}",
                  ),
                ),
            ],
          ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l.learnEmpty),
          ),
        for (final row in items)
          AppCard(
            child: ExpansionTile(
              key: PageStorageKey(row['id']),
              initiallyExpanded: widget.reference == row['id'],
              title: Text(row['title'].toString()),
              subtitle: Text(switch (category) {
                'assignment' =>
                  "${l.learnDeadline}: ${_date(l, row['due_at'])}",
                'material' =>
                  row['meeting_id'] == null
                      ? l.learnGeneral
                      : "${l.learnMeeting} ${meetings.where((m) => m['id'] == row['meeting_id']).firstOrNull?['number'] ?? ''}",
                _ => _date(l, row['published_at']),
              }),
              children: [
                if (widget.teacher)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusChip(
                      row['published_at'] == null ? l.learnDraft : l.published,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SelectionArea(
                      child: Text(
                        (row['description'] ??
                                row['instructions'] ??
                                row['body'])
                            .toString(),
                      ),
                    ),
                  ),
                ),
                _file(row['file']),
                if (Uri.tryParse(row['external_url']?.toString() ?? '')
                    case final uri?
                    when (uri.scheme == 'https' || uri.scheme == 'http') &&
                        uri.host.isNotEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.open_in_new),
                    label: Text(l.learnLink),
                    onPressed: _busy
                        ? null
                        : () => _action((_) async {
                            if (!await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            )) {
                              throw StateError('Link failed');
                            }
                          }, refresh: false),
                  ),
                if (widget.teacher)
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _edit(category, meetings, row),
                        child: Text(l.learnEdit),
                      ),
                      if (row['published_at'] != null)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _withdraw(category, row),
                          child: Text(l.learnWithdraw),
                        ),
                    ],
                  ),
                if (category == 'material' && !widget.teacher)
                  TextButton(
                    onPressed: _busy || row['completed'] == true
                        ? null
                        : () => _action(
                            (repo) => repo.complete(row['id'] as String),
                          ),
                    child: Text(
                      row['completed'] == true ? l.learnStudied : l.learnMark,
                    ),
                  ),
                if (category == 'assignment') ..._task(row, detail),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _task(AcademicRow task, AcademicRow detail) {
    final l = this.l;
    final submissions = _rows(task['submissions']);
    if (widget.teacher) {
      return [
        SectionTitle(l.learnRoster),
        for (final student in _rows(detail['roster']))
          ..._rosterRow(
            task,
            student,
            submissions
                .where((s) => s['enrollment_id'] == student['id'])
                .firstOrNull,
          ),
      ];
    }
    final submission = submissions.firstOrNull;
    final now = DateTime.parse(detail['server_now'] as String);
    final due = DateTime.parse(task['due_at'] as String);
    final canSend = now.isBefore(due) && submission?['graded_at'] == null;
    return [
      ListTile(
        title: Text(
          submission == null
              ? l.learnMissing
              : submission['graded_at'] == null
              ? l.learnSubmitted
              : l.learnGraded,
        ),
        subtitle: submission == null
            ? null
            : Text(_date(l, submission['submitted_at'])),
      ),
      if (submission != null) _file(submission['file']),
      if (submission?['score'] != null)
        ListTile(
          title: Text(
            "${l.learnScore}: ${submission?['score']} / ${task['max_score']}",
          ),
          subtitle: Text(
            "${l.learnFeedback}: ${submission?['feedback'] ?? ''}",
          ),
        ),
      if (!now.isBefore(due) && submission?['graded_at'] == null)
        Text(l.learnLate),
      if (canSend)
        FilledButton(
          onPressed: _busy ? null : () => _submit(task),
          child: Text(submission == null ? l.learnSubmit : l.learnReplace),
        ),
    ];
  }

  List<Widget> _rosterRow(
    AcademicRow task,
    AcademicRow student,
    AcademicRow? submission,
  ) => [
    ListTile(
      title: Text("${student['name']} · ${student['nim']}"),
      subtitle: Text(
        submission == null
            ? l.learnMissing
            : submission['score'] == null
            ? "${l.learnSubmitted} · ${_date(l, submission['submitted_at'])}"
            : "${l.learnScore}: ${submission['score']} / ${task['max_score']}\n${submission['feedback'] ?? ''}",
      ),
      trailing: submission != null && submission['score'] == null
          ? TextButton(
              onPressed: _busy ? null : () => _grade(task, student),
              child: Text(l.learnGrade),
            )
          : null,
    ),
    if (submission != null) _file(submission['file']),
  ];

  Future<void> _submit(AcademicRow task) async {
    final repo = ref.read(backendLearningRepositoryProvider);
    final sent = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => _SubmissionPage(id, task, repo)),
    );
    if (mounted && sent == true) _refresh();
  }

  Future<void> _grade(AcademicRow task, AcademicRow student) async {
    final l = this.l;
    final form = GlobalKey<FormState>();
    final max = task['max_score'] as num;
    double? score;
    var note = '';
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(student['name'] as String),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: InputDecoration(
                  labelText: "${l.learnScore} (0–$max)",
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (value) =>
                    score = double.tryParse(value.replaceAll(',', '.')),
                validator: (_) =>
                    score != null &&
                        score!.isFinite &&
                        score! >= 0 &&
                        score! <= max
                    ? null
                    : l.learnInvalidFields,
              ),
              TextFormField(
                decoration: InputDecoration(labelText: l.learnFeedback),
                maxLength: 4000,
                maxLines: 3,
                onChanged: (value) => note = value.trim(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: Text(l.accountSave),
          ),
        ],
      ),
    );
    if (mounted && save == true) {
      await _action(
        (repo) => repo.grade(
          task['id'] as String,
          student['id'] as String,
          score!,
          note,
        ),
      );
    }
  }
}

class _SubmissionPage extends StatefulWidget {
  const _SubmissionPage(this.classId, this.task, this.repo);
  final String classId;
  final AcademicRow task;
  final BackendLearningRepository repo;
  @override
  State<_SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<_SubmissionPage> {
  XFile? _file;
  AcademicRow? _uploaded;
  int? _size;
  String? _error;
  bool _busy = false;
  AppLocalizations get l => AppLocalizations.of(context);

  Future<void> _pick() async {
    try {
      final file = await openFile(acceptedTypeGroups: [learningFileTypes]);
      if (!mounted || file == null) return;
      final size = await file.length();
      if (!mounted) return;
      setState(() {
        if (size <= 0 || size > learningFileLimit) {
          _error = l.learnFileLimit;
        } else {
          _error = null;
          _uploaded = null;
          _file = file;
          _size = size;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = l.learnFileFailed);
    }
  }

  Future<void> _send() async {
    if (_busy || _file == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final taskId = widget.task['id'] as String;
    try {
      if (_uploaded == null) {
        final bytes = await _file!.readAsBytes();
        if (bytes.isEmpty || bytes.length > learningFileLimit) {
          throw const FormatException();
        }
        _uploaded = await widget.repo.upload(
          widget.classId,
          'submission',
          _file!.name,
          bytes,
          assignment: taskId,
        );
      }
      await widget.repo.submit(taskId, _uploaded!['id'] as String);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = backendLearningError(l, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: Text(l.learnSubmit)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SectionTitle(widget.task['title'] as String),
              Text(widget.task['instructions'] as String),
              Text("${l.learnDeadline}: ${_date(l, widget.task['due_at'])}"),
              ListTile(
                title: Text(_file?.name ?? l.learnAttachment),
                subtitle: Text(_size == null ? l.learnFileLimit : '$_size B'),
                trailing: IconButton(
                  onPressed: _busy ? null : _pick,
                  tooltip: l.learnAttachment,
                  icon: const Icon(Icons.attach_file),
                ),
              ),
              if (_busy) ...[
                const LinearProgressIndicator(),
                Text(l.learnSaving),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              FilledButton(
                onPressed: _busy || _file == null ? null : _send,
                child: Text(l.learnSubmit),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
