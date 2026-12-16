import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../models/learning.dart';
import '../providers/learning_providers.dart';
import 'learning_editor.dart';

class ElearningPage extends ConsumerStatefulWidget {
  const ElearningPage({super.key, this.reference});
  final String? reference;
  @override
  ConsumerState<ElearningPage> createState() => _ElearningPageState();
}

class _ElearningPageState extends ConsumerState<ElearningPage> {
  String query = '';
  bool tasksOnly = false;
  String? handledReference;
  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(learningRepositoryProvider);
    final l = AppLocalizations.of(context);
    if (repo == null) {
      if (!ref.watch(learningDemoProvider)) return const NotConnectedView();
      return CampusPage(
        title: l.elearning,
        children: [Text(l.learnUnavailable)],
      );
    }
    final classes = repo.classes();
    final all = [for (final c in classes) ...repo.items(c.id)];
    final material =
        all
            .where(
              (i) =>
                  i.kind == LearningKind.material &&
                  i.title.toLowerCase().contains(query),
            )
            .toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));
    final now = repo.now();
    final upcoming = all
        .where(
          (i) =>
              i.kind == LearningKind.assignment &&
              i.deadline!.isAfter(now) &&
              i.deadline!.difference(now) <= const Duration(days: 7) &&
              repo.submission(i) == null,
        )
        .toList;
    final filtered = classes
        .where(
          (c) =>
              '${c.code} ${c.title} ${c.lecturer}'.toLowerCase().contains(
                query,
              ) &&
              (!tasksOnly ||
                  repo
                      .items(c.id)
                      .any((i) => i.kind == LearningKind.assignment)),
        )
        .toList();
    Future<void> open(LearningClass c, {LearningItem? item}) async {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _CoursePage(c, item: item)),
      );
      if (mounted) setState(() {});
    }

    final reference = widget.reference;
    if (reference != null && handledReference != reference) {
      handledReference = reference;
      final item = all.where((i) => i.id == reference).firstOrNull;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (item != null) {
          open(classes.firstWhere((c) => c.id == item.classId), item: item);
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.noticeMissing)));
        }
      });
    }
    return CampusPage(
      title: l.elearning,
      subtitle: '${l.classes} · ${classes.length}',
      children: [
        TextField(
          onChanged: (q) => setState(() => query = q.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: l.searchLibrary,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(l.learnAll),
              selected: !tasksOnly,
              onSelected: (_) => setState(() => tasksOnly = false),
            ),
            ChoiceChip(
              label: Text(l.learnHasTasks),
              selected: tasksOnly,
              onSelected: (_) => setState(() => tasksOnly = true),
            ),
          ],
        ),
        if (material.isNotEmpty && !repo.teacher) ...[
          SectionTitle(l.latest),
          AppCard(
            onTap: () => open(
              classes.firstWhere((c) => c.id == material.first.classId),
              item: material.first,
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const ServiceIcon(Icons.menu_book),
              title: Text(material.first.title),
              subtitle: Text(formatLabel(l, material.first.format)),
            ),
          ),
        ],
        if (query.isEmpty && !repo.teacher && upcoming().isNotEmpty) ...[
          SectionTitle(l.learnUpcoming),
          for (final item in upcoming())
            ListTile(
              title: Text(item.title),
              subtitle: Text(_date(l, item.deadline!)),
              onTap: () => open(
                classes.firstWhere((c) => c.id == item.classId),
                item: item,
              ),
            ),
        ],
        SectionTitle(l.classes),
        if (filtered.isEmpty && !(material.isNotEmpty && !repo.teacher))
          Text(query.isEmpty ? l.noClass : l.noMatches),
        CardGrid(
          children: [
            for (final c in filtered)
              AppCard(
                onTap: () => open(c),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const ServiceIcon(Icons.menu_book_outlined),
                      title: Text('${c.title} (${c.credits} ${l.credits})'),
                      subtitle: Text(
                        '${c.code} · ${c.section} · ${c.lecturer}',
                      ),
                    ),
                    if (repo.teacher)
                      Text('${repo.items(c.id).length} · ${l.elearning}')
                    else ...[
                      Text(
                        '${l.learnProgress} · ${(repo.progress(c.id) * 100).round()}%',
                      ),
                      LinearProgressIndicator(value: repo.progress(c.id)),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

String _date(AppLocalizations l, DateTime time) =>
    DateFormat.yMMMd(l.localeName).add_Hm().format(time);

class _CoursePage extends ConsumerStatefulWidget {
  const _CoursePage(this.course, {this.item});
  final LearningClass course;
  final LearningItem? item;
  @override
  ConsumerState<_CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends ConsumerState<_CoursePage> {
  bool _opened = false;
  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _detail(LearningItem item) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => _ItemPage(item)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(learningRepositoryProvider);
    final c = widget.course;
    if (repo == null || !repo.classes().any((course) => course.id == c.id)) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.learnUnavailable)),
      );
    }
    if (widget.item != null && !_opened) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _detail(widget.item!);
      });
    }
    final items = repo.items(c.id);
    Future<void> edit(LearningKind kind, [LearningItem? item]) async {
      final result = await showDialog<bool>(
        context: context,
        builder: (_) => LearningEditor(
          c,
          kind,
          repo,
          ref.read(learningStorageProvider),
          original: item,
        ),
      );
      if (result == true && mounted) {
        setState(() {});
        _message(l.learnDone);
      }
    }

    Future<void> remove(LearningItem item) async {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.learnDelete),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
      try {
        repo.remove(item);
        setState(() {});
      } on LearningIssue {
        _message(l.learnError);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.elearning)),
      body: SafeArea(
        child: CampusPage(
          title: c.title,
          subtitle: '${c.code} · ${c.section} · ${c.lecturer}',
          children: [
            if (repo.teacher)
              Wrap(
                spacing: 8,
                children: [
                  for (final kind in LearningKind.values)
                    OutlinedButton.icon(
                      onPressed: () => edit(kind),
                      icon: const Icon(Icons.add),
                      label: Text('${l.learnAdd} ${kindLabel(l, kind)}'),
                    ),
                ],
              )
            else
              LinearProgressIndicator(value: repo.progress(c.id)),
            for (var week = 1; week <= 16; week++) ...[
              SectionTitle('${l.learnMeeting} $week'),
              AppCard(
                child: Column(
                  children: [
                    if (!items.any((i) => i.meeting == week))
                      Text(l.learnEmpty),
                    for (final item in items.where((i) => i.meeting == week))
                      ListTile(
                        onTap: () => _detail(item),
                        title: Text(item.title),
                        subtitle: Text(
                          '${kindLabel(l, item.kind)} · ${!item.published
                              ? l.learnDraft
                              : item.deadline == null
                              ? _date(l, item.updated)
                              : _date(l, item.deadline!)}'
                          '${repo.teacher && item.kind == LearningKind.assignment ? ' · ${repo.roster(item).where((r) => r.submission != null).length}/${repo.roster(item).length}' : ''}',
                        ),
                        trailing: repo.teacher
                            ? PopupMenuButton<bool>(
                                onSelected: (v) =>
                                    v ? edit(item.kind, item) : remove(item),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: true,
                                    child: Text(l.learnEdit),
                                  ),
                                  PopupMenuItem(
                                    value: false,
                                    child: Text(l.learnDelete),
                                  ),
                                ],
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemPage extends ConsumerStatefulWidget {
  const _ItemPage(this.item);
  final LearningItem item;
  @override
  ConsumerState<_ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends ConsumerState<_ItemPage> {
  LearningFile? selected;
  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(learningRepositoryProvider);
    final storage = ref.watch(learningStorageProvider);
    final original = widget.item;
    final item =
        repo == null || !repo.classes().any((c) => c.id == original.classId)
        ? null
        : repo
              .items(original.classId)
              .where((i) => i.id == original.id)
              .firstOrNull;
    if (repo == null || item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.learnUnavailable)),
      );
    }
    final assignment = item.kind == LearningKind.assignment;
    final own = assignment && !repo.teacher ? repo.submission(item) : null;
    final pastDeadline =
        item.deadline != null && repo.now().isAfter(item.deadline!);
    String status(Submission? s) => s?.score != null
        ? l.learnGraded
        : s != null
        ? l.learnSubmitted
        : pastDeadline
        ? l.learnLate
        : l.learnMissing;
    void mutate(void Function() action) {
      try {
        action();
        setState(() {});
        _message(l.learnDone);
      } on LearningIssue catch (e) {
        _message(e == LearningIssue.deadline ? l.learnLate : l.learnError);
      }
    }

    Widget file(LearningFile f) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(storage.describe(f)),
        TextButton(
          onPressed: () => _message(l.learnMockFile),
          child: Text(l.learnDownload),
        ),
      ],
    );
    Future<void> grade(SubmissionRow row) async {
      var score = row.submission?.score?.toString() ?? '';
      var feedback = row.submission?.feedback ?? '';
      await showDialog<void>(
        context: context,
        builder: (ctx) {
          bool invalid = false;
          return StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
              scrollable: true,
              title: Text(row.name),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: score,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: '${l.learnScore} / ${item.maximum}',
                    ),
                    onChanged: (v) => score = v,
                  ),
                  TextFormField(
                    initialValue: feedback,
                    decoration: InputDecoration(labelText: l.learnFeedback),
                    onChanged: (v) => feedback = v,
                  ),
                  if (invalid) Text(l.learnError),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    try {
                      repo.grade(
                        item,
                        row.id,
                        double.tryParse(score) ?? double.nan,
                        feedback,
                      );
                      Navigator.pop(ctx);
                    } on LearningIssue {
                      refresh(() => invalid = true);
                    }
                  },
                  child: Text(l.save),
                ),
              ],
            ),
          );
        },
      );
      if (mounted) setState(() {});
    }

    return Scaffold(
      appBar: AppBar(title: Text(kindLabel(l, item.kind))),
      body: SafeArea(
        child: CampusPage(
          title: item.title,
          subtitle:
              '${l.learnMeeting} ${item.meeting} · ${_date(l, item.updated)}',
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item.kind == LearningKind.material)
                    Text(formatLabel(l, item.format)),
                  SelectableText(item.body),
                  if (item.attachment != null) file(item.attachment!),
                  if (item.url != null)
                    TextButton(
                      onPressed: () async {
                        try {
                          if (!await launchUrl(
                                item.url!,
                                mode: LaunchMode.externalApplication,
                              ) &&
                              mounted) {
                            _message(l.learnError);
                          }
                        } catch (_) {
                          if (mounted) _message(l.learnError);
                        }
                      },
                      child: Text(item.url.toString()),
                    ),
                  if (item.kind == LearningKind.material && !repo.teacher)
                    FilledButton(
                      onPressed: repo.studied(item)
                          ? null
                          : () => mutate(() => repo.mark(item)),
                      child: Text(
                        repo.studied(item) ? l.learnStudied : l.learnMark,
                      ),
                    ),
                  if (assignment)
                    Text('${l.learnDeadline} · ${_date(l, item.deadline!)}'),
                ],
              ),
            ),
            if (assignment && repo.teacher) ...[
              SectionTitle(l.learnRoster),
              for (final row in repo.roster(item))
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.name),
                      StatusChip(status(row.submission)),
                      if (row.submission case final submission?) ...[
                        file(submission.file),
                        Text(_date(l, submission.time)),
                        if (submission.score != null)
                          Text(
                            '${submission.score} / ${item.maximum} · ${submission.feedback}',
                          ),
                        TextButton(
                          onPressed: () => grade(row),
                          child: Text(l.learnGrade),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
            if (assignment && !repo.teacher) ...[
              SectionTitle(l.learnSubmit),
              StatusChip(status(own)),
              if (own != null) ...[
                file(own.file),
                Text(_date(l, own.time)),
                if (own.score != null)
                  Text(
                    '${l.learnScore} ${own.score} / ${item.maximum}\n${l.learnFeedback} · ${own.feedback}',
                  ),
              ],
              if (!pastDeadline && own?.score == null) ...[
                Text(l.learnMockFile),
                TextButton(
                  onPressed: () async {
                    try {
                      final f = await chooseLearningFile(storage);
                      if (f != null && mounted) setState(() => selected = f);
                    } catch (_) {
                      if (mounted) _message(l.learnError);
                    }
                  },
                  child: Text(l.learnAttachment),
                ),
                if (selected != null) Text(storage.describe(selected!)),
                FilledButton(
                  onPressed: selected == null
                      ? null
                      : () => mutate(() {
                          repo.submit(item, selected!);
                          selected = null;
                        }),
                  child: Text(own == null ? l.learnSubmit : l.learnReplace),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
