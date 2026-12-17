import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../models/lecturer_models.dart';
import '../../academic/repositories/meeting_repository.dart';
import '../../schedule/pages/meeting_schedule_list.dart';
import '../providers/lecturer_providers.dart';

String _issueText(AppLocalizations l, GradeIssue i) => switch (i) {
  GradeIssue.unauthorized => l.unauthorized,
  GradeIssue.weightTotal => l.weightTotalErr,
  GradeIssue.scoreRange => l.scoreRangeErr,
  GradeIssue.incomplete => l.incompleteErr,
  GradeIssue.locked => l.lockedErr,
};

class ClassDetailPage extends ConsumerWidget {
  const ClassDetailPage(this.classId, {super.key});
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(lecturerProvider).value;
    final matches = data?.classes.where((c) => c.info.classId == classId);
    if (matches == null || matches.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final cls = matches.first;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(cls.info.name),
          bottom: TabBar(
            tabs: [
              Tab(text: l.studentList),
              Tab(text: l.schedule),
              Tab(text: l.gradeTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [_StudentsTab(cls), _ScheduleTab(cls), _GradesTab(cls)],
        ),
      ),
    );
  }
}

class _StudentsTab extends StatefulWidget {
  const _StudentsTab(this.cls);
  final TeachingClass cls;
  @override
  State<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = widget.cls.students.where(
      (s) => '${s.name} ${s.nim}'.toLowerCase().contains(_query.toLowerCase()),
    );
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: l.searchStudent,
            border: const OutlineInputBorder(),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final s in rows)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(s.name),
            subtitle: Text(s.nim),
          ),
      ],
    );
  }
}

class _ScheduleTab extends ConsumerWidget {
  const _ScheduleTab(this.cls);
  final TeachingClass cls;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = cls.info;
    final planned = ref.watch(plannedMeetingsProvider);
    final meetings = planned.value?.where((m) => m.classId == c.classId).toList() ?? [];
    final day = DateFormat.EEEE(
      l.localeName,
    ).format(DateTime(2026, 12, 13 + c.day));
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (meetings.isNotEmpty) MeetingScheduleList(meetings) else AppCard(
          child: Text(
            '${c.code} ${c.name}\n$day, ${c.start} - ${c.end}\n${l.room} ${c.room}',
          ),
        ),
      ],
    );
  }
}

class _GradesTab extends ConsumerWidget {
  const _GradesTab(this.cls);
  final TeachingClass cls;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(dynamic repo) action,
    String ok,
  ) async {
    final l = AppLocalizations.of(context);
    final issue = await ref
        .read(lecturerProvider.notifier)
        .run((repo) => action(repo));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(issue == null ? ok : _issueText(l, issue))),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = cls.info.classId;

    Future<void> weights() async {
      final res = await showDialog<Map<String, String>>(
        context: context,
        builder: (_) => _FieldsDialog(
          title: l.weights,
          fields: [
            for (final c in cls.components)
              (id: c.id, label: '${c.name} (%)', initial: '${c.weight}'),
          ],
          validator: (v) =>
              (int.tryParse(v) ?? 0) > 0 ? null : l.weightTotalErr,
        ),
      );
      if (res == null || !context.mounted) return;
      await _act(
        context,
        ref,
        (repo) => repo.saveWeights(id, {
          for (final e in res.entries) e.key: int.parse(e.value),
        }),
        l.savedOk,
      );
    }

    Future<void> scores(StudentRow s) async {
      final res = await showDialog<Map<String, String>>(
        context: context,
        builder: (_) => _FieldsDialog(
          title: s.name,
          fields: [
            for (final c in cls.components)
              (
                id: c.id,
                label: '${c.name} (${c.weight}%)',
                initial: cls.score(s.enrollmentId, c.id)?.toString() ?? '',
              ),
          ],
          validator: (v) {
            if (v.isEmpty) return null;
            final n = double.tryParse(v);
            return n == null || !n.isFinite || n < 0 || n > 100
                ? l.scoreRangeErr
                : null;
          },
        ),
      );
      if (res == null || !context.mounted) return;
      for (final e in res.entries.where((e) => e.value.isNotEmpty)) {
        final issue = await ref
            .read(lecturerProvider.notifier)
            .run(
              (repo) =>
                  repo.setScore(s.enrollmentId, e.key, double.parse(e.value)),
            );
        if (issue != null && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(_issueText(l, issue))));
          return;
        }
      }
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.savedOk)));
      }
    }

    Future<void> publish() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          content: Text(l.publishConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: Text(l.publishGrades),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      await _act(context, ref, (repo) => repo.publish(id), l.publishedOk);
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${cls.components.map((c) => '${c.name} ${c.weight}%').join(', ')} (${cls.weightTotal}%)',
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  OutlinedButton(
                    onPressed: cls.published ? null : weights,
                    child: Text(l.weights),
                  ),
                  FilledButton(
                    onPressed: cls.published ? null : publish,
                    child: Text(l.publishGrades),
                  ),
                  if (cls.published) StatusChip(l.published),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final s in cls.students)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          cls.finalScoreOf(s.enrollmentId) == null
                              ? '${s.nim}, ${l.notEntered}'
                              : '${s.nim}, ${l.finalScore}: ${cls.finalScoreOf(s.enrollmentId)!.toStringAsFixed(1)}',
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: cls.published ? null : () => scores(s),
                    child: Text(l.enterScores),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({
    required this.title,
    required this.fields,
    required this.validator,
  });
  final String title;
  final List<({String id, String label, String initial})> fields;
  final String? Function(String value) validator;
  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final f in widget.fields) f.id: TextEditingController(text: f.initial),
  };

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: TextFormField(
                    controller: _controllers[f.id],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: f.label,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => widget.validator((v ?? '').trim()),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, {
                for (final e in _controllers.entries)
                  e.key: e.value.text.trim(),
              });
            }
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
