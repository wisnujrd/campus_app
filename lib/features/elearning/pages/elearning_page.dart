import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../models/learning.dart';
import '../providers/learning_providers.dart';
import '../repositories/elearning_repository.dart';
import 'learning_editor.dart';

class _HomeData {
  _HomeData(this.classes, this.items, this.progress, this.submissions);
  final List<LearningClass> classes;
  final Map<String, List<LearningItem>> items;
  final Map<String, double> progress;
  final Map<String, Submission?> submissions;

  List<LearningItem> get all => [for (final list in items.values) ...list];
}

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
  ElearningRepository? _repo;
  Future<_HomeData>? _future;

  Future<_HomeData> _fetch(ElearningRepository repo) async {
    final classes = await repo.classes();
    final entries = await Future.wait(
      classes.map((course) async {
        final items = await repo.items(course.id);
        final progress = await repo.progress(course.id);
        final submissions = <String, Submission?>{};
        if (!repo.teacher) {
          for (final item in items.where(
            (item) => item.kind == LearningKind.assignment,
          )) {
            submissions[item.id] = await repo.submission(item);
          }
        }
        return (
          classId: course.id,
          items: items,
          progress: progress,
          submissions: submissions,
        );
      }),
    );
    return _HomeData(
      classes,
      {for (final entry in entries) entry.classId: entry.items},
      {for (final entry in entries) entry.classId: entry.progress},
      {
        for (final entry in entries)
          for (final pair in entry.submissions.entries) pair.key: pair.value,
      },
    );
  }

  void _load(ElearningRepository repo) {
    _repo = repo;
    _future = _fetch(repo);
  }

  void _reload() {
    final repo = _repo;
    if (repo == null) return;
    setState(() {
      _future = _fetch(repo);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(elearningRepositoryProvider);
    if (repo == null) {
      if (!ref.watch(learningDemoProvider)) return const NotConnectedView();
      return CampusPage(
        title: l.elearning,
        children: [Text(l.learnUnavailable)],
      );
    }
    if (!identical(repo, _repo) || _future == null) _load(repo);
    return FutureBuilder<_HomeData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return CampusPage(
            title: l.elearning,
            children: const [LoadingView()],
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return CampusPage(
            title: l.elearning,
            children: [
              MessageView(
                icon: Icons.error_outline,
                message: l.learnError,
                action: OutlinedButton(
                  onPressed: _reload,
                  child: Text(l.attRetry),
                ),
              ),
            ],
          );
        }
        return _home(context, l, repo, snapshot.data!);
      },
    );
  }

  Widget _home(
    BuildContext context,
    AppLocalizations l,
    ElearningRepository repo,
    _HomeData data,
  ) {
    final classes = data.classes;
    final all = data.all;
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
              i.deadline != null &&
              i.deadline!.isAfter(now) &&
              i.deadline!.difference(now) <= const Duration(days: 7) &&
              data.submissions[i.id] == null,
        )
        .toList();
    final filtered = classes
        .where(
          (c) =>
              '${c.code} ${c.title} ${c.lecturer}'.toLowerCase().contains(
                query,
              ) &&
              (!tasksOnly ||
                  (data.items[c.id] ?? const []).any(
                    (i) => i.kind == LearningKind.assignment,
                  )),
        )
        .toList();
    Future<void> open(LearningClass c, {LearningItem? item}) async {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _CoursePage(c, item: item)),
      );
      if (mounted) _reload();
    }

    final reference = widget.reference;
    if (reference != null && handledReference != reference) {
      handledReference = reference;
      final item = all.where((i) => i.id == reference).firstOrNull;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final course = item == null
            ? null
            : classes.where((c) => c.id == item.classId).firstOrNull;
        if (item != null && course != null) {
          open(course, item: item);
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
            onTap: () {
              final course = classes
                  .where((c) => c.id == material.first.classId)
                  .firstOrNull;
              if (course != null) open(course, item: material.first);
            },
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const ServiceIcon(Icons.menu_book),
              title: Text(material.first.title),
              subtitle: Text(formatLabel(l, material.first.format)),
            ),
          ),
        ],
        if (query.isEmpty && !repo.teacher && upcoming.isNotEmpty) ...[
          SectionTitle(l.learnUpcoming),
          for (final item in upcoming)
            ListTile(
              title: Text(item.title),
              subtitle: Text(_date(l, item.deadline!)),
              onTap: () {
                final course = classes
                    .where((c) => c.id == item.classId)
                    .firstOrNull;
                if (course != null) open(course, item: item);
              },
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
                      Text(
                        '${(data.items[c.id] ?? const []).length} · ${l.elearning}',
                      )
                    else ...[
                      Text(
                        '${l.learnProgress} · ${((data.progress[c.id] ?? 0) * 100).round()}%',
                      ),
                      LinearProgressIndicator(
                        value: (data.progress[c.id] ?? 0)
                            .clamp(0.0, 1.0)
                            .toDouble(),
                      ),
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

class _CourseData {
  _CourseData(this.items, this.progress, this.counts);
  final List<LearningItem> items;
  final double progress;
  final Map<String, ({int done, int total})> counts;
}

class _CoursePage extends ConsumerStatefulWidget {
  const _CoursePage(this.course, {this.item});
  final LearningClass course;
  final LearningItem? item;
  @override
  ConsumerState<_CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends ConsumerState<_CoursePage> {
  bool _opened = false;
  ElearningRepository? _repo;
  Future<_CourseData>? _future;

  Future<_CourseData> _fetch(ElearningRepository repo) async {
    final items = await repo.items(widget.course.id);
    final progress = await repo.progress(widget.course.id);
    final counts = <String, ({int done, int total})>{};
    if (repo.teacher) {
      for (final item in items.where(
        (item) => item.kind == LearningKind.assignment,
      )) {
        final roster = await repo.roster(item);
        counts[item.id] = (
          done: roster.where((row) => row.submission != null).length,
          total: roster.length,
        );
      }
    }
    return _CourseData(items, progress, counts);
  }

  void _reload() {
    final repo = _repo;
    if (repo == null) return;
    setState(() {
      _future = _fetch(repo);
    });
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _detail(LearningItem item) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => _ItemPage(item)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(elearningRepositoryProvider);
    final c = widget.course;
    if (repo == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.learnUnavailable)),
      );
    }
    if (!identical(repo, _repo) || _future == null) {
      _repo = repo;
      _future = _fetch(repo);
    }
    return FutureBuilder<_CourseData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text(l.elearning)),
            body: const LoadingView(),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(l.elearning)),
            body: MessageView(
              icon: Icons.error_outline,
              message: l.learnUnavailable,
              action: OutlinedButton(
                onPressed: _reload,
                child: Text(l.attRetry),
              ),
            ),
          );
        }
        final data = snapshot.data!;
        final items = data.items;
        if (widget.item != null && !_opened) {
          _opened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final latest = items
                .where((item) => item.id == widget.item!.id)
                .firstOrNull;
            if (latest != null) _detail(latest);
          });
        }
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
            _reload();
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
            await repo.remove(item);
            if (mounted) _reload();
          } on LearningIssue {
            if (mounted) _message(l.learnError);
          } catch (_) {
            if (mounted) _message(l.learnError);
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
                  LinearProgressIndicator(
                    value: data.progress.clamp(0.0, 1.0).toDouble(),
                  ),
                for (var week = 1; week <= 16; week++) ...[
                  SectionTitle('${l.learnMeeting} $week'),
                  AppCard(
                    child: Column(
                      children: [
                        if (!items.any((i) => i.meeting == week))
                          Text(l.learnEmpty),
                        for (final item in items.where(
                          (i) => i.meeting == week,
                        ))
                          ListTile(
                            onTap: () => _detail(item),
                            title: Text(item.title),
                            subtitle: Text(
                              '${kindLabel(l, item.kind)} · ${!item.published
                                  ? l.learnDraft
                                  : item.deadline == null
                                  ? _date(l, item.updated)
                                  : _date(l, item.deadline!)}'
                              '${repo.teacher && item.kind == LearningKind.assignment ? ' · ${data.counts[item.id]?.done ?? 0}/${data.counts[item.id]?.total ?? 0}' : ''}',
                            ),
                            trailing: repo.teacher
                                ? PopupMenuButton<bool>(
                                    onSelected: (v) => v
                                        ? edit(item.kind, item)
                                        : remove(item),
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
      },
    );
  }
}

class _ItemData {
  _ItemData(
    this.item, {
    this.own,
    this.studied = false,
    this.roster = const [],
  });
  final LearningItem item;
  final Submission? own;
  final bool studied;
  final List<SubmissionRow> roster;
}

class _ItemPage extends ConsumerStatefulWidget {
  const _ItemPage(this.item);
  final LearningItem item;
  @override
  ConsumerState<_ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends ConsumerState<_ItemPage> {
  LearningUpload? selected;
  ElearningRepository? _repo;
  Future<_ItemData>? _future;
  bool _running = false;

  Future<_ItemData> _fetch(ElearningRepository repo) async {
    final items = await repo.items(widget.item.classId);
    final item = items.where((row) => row.id == widget.item.id).firstOrNull;
    if (item == null) throw LearningIssue.forbidden;
    final assignment = item.kind == LearningKind.assignment;
    final own = assignment && !repo.teacher
        ? await repo.submission(item)
        : null;
    final studied = item.kind == LearningKind.material && !repo.teacher
        ? await repo.studied(item)
        : false;
    final roster = assignment && repo.teacher
        ? await repo.roster(item)
        : const <SubmissionRow>[];
    return _ItemData(item, own: own, studied: studied, roster: roster);
  }

  void _reload() {
    final repo = _repo;
    if (repo == null) return;
    setState(() {
      _future = _fetch(repo);
    });
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _mutate(Future<void> Function() action) async {
    if (_running) return;
    setState(() => _running = true);
    try {
      await action();
      if (!mounted) return;
      _reload();
      _message(AppLocalizations.of(context).learnDone);
    } on LearningIssue catch (error) {
      if (mounted) {
        _message(
          error == LearningIssue.deadline
              ? AppLocalizations.of(context).learnLate
              : AppLocalizations.of(context).learnError,
        );
      }
    } catch (_) {
      if (mounted) _message(AppLocalizations.of(context).learnError);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(elearningRepositoryProvider);
    if (repo == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.learnUnavailable)),
      );
    }
    if (!identical(repo, _repo) || _future == null) {
      _repo = repo;
      _future = _fetch(repo);
    }
    return FutureBuilder<_ItemData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text(kindLabel(l, widget.item.kind))),
            body: const LoadingView(),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          final unavailable = snapshot.error is LearningIssue;
          return Scaffold(
            appBar: AppBar(title: Text(kindLabel(l, widget.item.kind))),
            body: unavailable
                ? Center(child: Text(l.learnUnavailable))
                : MessageView(
                    icon: Icons.error_outline,
                    message: l.learnError,
                    action: OutlinedButton(
                      onPressed: _reload,
                      child: Text(l.attRetry),
                    ),
                  ),
          );
        }
        final data = snapshot.data!;
        final item = data.item;
        final assignment = item.kind == LearningKind.assignment;
        final own = data.own;
        final storage = ref.watch(learningStorageProvider);
        final pastDeadline =
            item.deadline != null && repo.now().isAfter(item.deadline!);
        String status(Submission? s) => s?.score != null
            ? l.learnGraded
            : s != null
            ? l.learnSubmitted
            : pastDeadline
            ? l.learnLate
            : l.learnMissing;

        Future<void> openAttachment(
          LearningFile f,
          String? attachmentId,
        ) async {
          if (attachmentId == null) {
            _message(l.learnMockFile);
            return;
          }
          try {
            final url = await repo.fileUrl(attachmentId);
            if (url == null || !mounted) return;
            final opened = await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
            if (!opened && mounted) _message(l.learnError);
          } catch (_) {
            if (mounted) _message(l.learnError);
          }
        }

        Widget file(LearningFile f, String? attachmentId) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(storage.describe(f)),
            TextButton(
              onPressed: () => openAttachment(f, attachmentId),
              child: Text(
                attachmentId == null ? l.learnDownload : l.learnOpenAttachment,
              ),
            ),
          ],
        );

        Future<void> grade(SubmissionRow row) async {
          var score = row.submission?.score?.toString() ?? '';
          var feedback = row.submission?.feedback ?? '';
          await showDialog<void>(
            context: context,
            builder: (ctx) {
              var invalid = false;
              var saving = false;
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
                      onPressed: saving
                          ? null
                          : () async {
                              refresh(() => saving = true);
                              try {
                                await repo.grade(
                                  item,
                                  row.id,
                                  double.tryParse(score) ?? double.nan,
                                  feedback,
                                );
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } on LearningIssue {
                                if (ctx.mounted) {
                                  refresh(() {
                                    saving = false;
                                    invalid = true;
                                  });
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  refresh(() {
                                    saving = false;
                                    invalid = true;
                                  });
                                }
                              }
                            },
                      child: Text(l.save),
                    ),
                  ],
                ),
              );
            },
          );
          if (mounted) _reload();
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
                      if (item.attachment != null)
                        file(item.attachment!, item.attachmentId),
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
                          onPressed: _running || data.studied
                              ? null
                              : () => _mutate(() => repo.mark(item)),
                          child: Text(
                            data.studied ? l.learnStudied : l.learnMark,
                          ),
                        ),
                      if (assignment)
                        Text(
                          '${l.learnDeadline} · ${_date(l, item.deadline!)}',
                        ),
                    ],
                  ),
                ),
                if (assignment && repo.teacher) ...[
                  SectionTitle(l.learnRoster),
                  for (final row in data.roster)
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.name),
                          StatusChip(status(row.submission)),
                          if (row.submission case final submission?) ...[
                            file(submission.file, submission.attachmentId),
                            Text(_date(l, submission.time)),
                            if (submission.score != null)
                              Text(
                                '${submission.score} / ${item.maximum} · ${submission.feedback ?? ''}',
                              ),
                            TextButton(
                              onPressed: _running ? null : () => grade(row),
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
                    file(own.file, own.attachmentId),
                    Text(_date(l, own.time)),
                    if (own.score != null)
                      Text(
                        '${l.learnScore} ${own.score} / ${item.maximum}\n${l.learnFeedback} · ${own.feedback ?? ''}',
                      ),
                  ],
                  if (!pastDeadline && own?.score == null) ...[
                    Text(repo.demo ? l.learnMockFile : l.learnStoredFile),
                    TextButton(
                      onPressed: _running
                          ? null
                          : () async {
                              try {
                                final f = await chooseLearningUpload(storage);
                                if (f != null && mounted) {
                                  setState(() => selected = f);
                                }
                              } catch (_) {
                                if (mounted) _message(l.learnError);
                              }
                            },
                      child: Text(l.learnAttachment),
                    ),
                    if (selected != null)
                      Text(
                        storage.describe((
                          name: selected!.name,
                          size: selected!.size,
                        )),
                      ),
                    FilledButton(
                      onPressed: selected == null || _running
                          ? null
                          : () async {
                              final file = selected!;
                              await _mutate(() async {
                                await repo.submit(item, file);
                                if (mounted) {
                                  setState(() => selected = null);
                                }
                              });
                            },
                      child: Text(
                        _running
                            ? l.learnUploading
                            : own == null
                            ? l.learnSubmit
                            : l.learnReplace,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
