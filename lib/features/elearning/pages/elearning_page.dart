import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/intl.dart';
import '../../../core/errors/error_cause.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../models/learning.dart';
import '../providers/learning_providers.dart';
import '../repositories/learning_repository.dart';
import 'learning_editor.dart';

/// The repository, or null after showing why there is none.
LearningRepository? _repository(WidgetRef ref, void Function(Object) failed) {
  try {
    return ref.watch(learningRepositoryProvider);
  } catch (e) {
    failed(e);
    return null;
  }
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
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Object? failure;
    final repo = _repository(ref, (e) => failure = e);
    if (repo == null) {
      if (causedBy<FeatureUnavailable>(failure!)) {
        return const NotConnectedView();
      }
      return CampusPage(
        title: l.elearning,
        children: [Text(l.learnUnavailable)],
      );
    }
    return ref
        .watch(learningBoardProvider)
        .when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorStateView(
            error: e,
            onRetry: () => ref.invalidate(learningBoardProvider),
          ),
          data: (board) => _content(l, repo, board),
        );
  }

  Widget _content(
    AppLocalizations l,
    LearningRepository repo,
    LearningBoard board,
  ) {
    final classes = board.classes;
    final all = board.items;
    final material =
        all
            .where(
              (i) =>
                  i.kind == LearningKind.material &&
                  i.published &&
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
              board.submission(i) == null,
        )
        .toList();
    final filtered = classes
        .where(
          (c) =>
              '${c.code} ${c.title} ${c.lecturer}'.toLowerCase().contains(
                query,
              ) &&
              (!tasksOnly ||
                  board
                      .itemsOf(c.id)
                      .any((i) => i.kind == LearningKind.assignment)),
        )
        .toList();
    Future<void> open(LearningClass c, {LearningItem? item}) async {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _CoursePage(c, item: item)),
      );
    }

    final reference = widget.reference;
    if (reference != null && handledReference != reference) {
      handledReference = reference;
      final item = board.item(reference);
      final course = item == null ? null : board.course(item.classId);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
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
            onTap: () => open(
              board.course(material.first.classId)!,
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
        if (query.isEmpty && !repo.teacher && upcoming.isNotEmpty) ...[
          SectionTitle(l.learnUpcoming),
          for (final item in upcoming)
            ListTile(
              title: Text(item.title),
              subtitle: Text(_date(l, item.deadline!)),
              onTap: () => open(board.course(item.classId)!, item: item),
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
                      Text('${board.itemsOf(c.id).length} · ${l.elearning}')
                    else ...[
                      Text(
                        '${l.learnProgress} · ${(board.progress(c.id) * 100).round()}%',
                      ),
                      LinearProgressIndicator(value: board.progress(c.id)),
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

/// Reloads what an action may have changed. Takes the container so that it
/// also works after the page that started the action is gone.
void _reload(ProviderContainer container) {
  container.invalidate(learningBoardProvider);
  container.invalidate(learningRosterProvider);
}

/// Shown when a class or an item is gone or the page has no repository.
Widget _missing(AppLocalizations l) => Scaffold(
  appBar: AppBar(),
  body: Center(child: Text(l.noticeMissing)),
);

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
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = _repository(ref, (_) {});
    if (repo == null) return _missing(l);
    final loaded = ref.watch(learningBoardProvider);
    final board = loaded.value;
    if (board == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.elearning)),
        body: loaded.hasError
            ? ErrorStateView(
                error: loaded.error!,
                onRetry: () => ref.invalidate(learningBoardProvider),
              )
            : const LoadingView(),
      );
    }
    final c = board.course(widget.course.id);
    if (c == null) return _missing(l);
    if (widget.item != null && !_opened) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _detail(widget.item!);
      });
    }
    final items = board.itemsOf(c.id);
    Future<void> edit(LearningKind kind, [LearningItem? item]) async {
      final container = ProviderScope.containerOf(context, listen: false);
      final result = await showDialog<bool>(
        context: context,
        builder: (_) => LearningEditor(
          c,
          kind,
          repo,
          original: item,
          pick: ref.read(learningPickerProvider),
        ),
      );
      if (result != true) return;
      _reload(container);
      if (mounted) _message(l.learnDone);
    }

    Future<void> remove(LearningItem item) async {
      final container = ProviderScope.containerOf(context, listen: false);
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
      if (yes != true) return;
      try {
        await repo.remove(item);
      } catch (e) {
        if (mounted) _message(learningMessage(l, e, repo));
      }
      _reload(container);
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
              LinearProgressIndicator(value: board.progress(c.id)),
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
                          '${repo.teacher && item.kind == LearningKind.assignment ? ' · ${board.received(item).length}/${board.rosterSizes[c.id] ?? 0}' : ''}',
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
  LearningAttachment? selected;
  bool busy = false;
  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Runs an action, then reloads what it may have changed. Failures show a
  /// localized message only.
  Future<void> _act(
    AppLocalizations l,
    LearningRepository repo,
    Future<void> Function() action,
  ) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => busy = true);
    try {
      await action();
      if (mounted) _message(l.learnDone);
    } catch (e) {
      if (mounted) _message(learningMessage(l, e, repo));
    }
    _reload(container);
    if (mounted) setState(() => busy = false);
  }

  Future<void> _open(
    AppLocalizations l,
    LearningRepository repo,
    LearningAttachment file,
  ) async {
    if (repo.simulated) return _message(l.learnMockFile);
    final launch = ref.read(learningLauncherProvider);
    try {
      final link = await repo.download(file);
      if (link == null || !await launch(link)) {
        if (mounted) _message(l.actionFailed);
      }
    } catch (e) {
      if (mounted) _message(learningMessage(l, e, repo));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = _repository(ref, (_) {});
    final board = ref.watch(learningBoardProvider).value;
    final item = board?.item(widget.item.id);
    if (repo == null || board == null || item == null) return _missing(l);
    final storage = repo.storage;
    final assignment = item.kind == LearningKind.assignment;
    final own = assignment && !repo.teacher ? board.submission(item) : null;
    final pastDeadline =
        item.deadline != null && repo.now().isAfter(item.deadline!);
    final studied = board.isStudied(item);
    String status(Submission? s) => s?.score != null
        ? l.learnGraded
        : s != null
        ? l.learnSubmitted
        : pastDeadline
        ? l.learnLate
        : l.learnMissing;

    Widget file(LearningAttachment f) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(storage.describe(f.file)),
        TextButton(
          onPressed: () => _open(l, repo, f),
          child: Text(repo.simulated ? l.learnDownload : l.learnFileOpen),
        ),
      ],
    );
    Future<void> grade(SubmissionRow row) async {
      var score = row.submission?.score?.toString() ?? '';
      var feedback = row.submission?.feedback ?? '';
      final container = ProviderScope.containerOf(context, listen: false);
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          String? problem;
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
                    inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                    decoration: InputDecoration(labelText: l.learnFeedback),
                    onChanged: (v) => feedback = v,
                  ),
                  if (problem != null) Text(problem!),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(ctx),
                  child: Text(l.cancel),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          refresh(() {
                            saving = true;
                            problem = null;
                          });
                          try {
                            await repo.grade(
                              item,
                              row.id,
                              double.tryParse(score) ?? double.nan,
                              feedback,
                            );
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            if (ctx.mounted) {
                              refresh(() {
                                saving = false;
                                problem = learningMessage(l, e, repo);
                              });
                            }
                          }
                        },
                  child: saving ? learningBusy : Text(l.save),
                ),
              ],
            ),
          );
        },
      );
      if (saved == true) {
        _reload(container);
        if (mounted) _message(l.learnDone);
      }
    }

    Widget roster() => ref
        .watch(learningRosterProvider(item))
        .when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorStateView(
            error: e,
            onRetry: () => ref.invalidate(learningRosterProvider(item)),
          ),
          data: (rows) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in rows)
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
                            '${submission.score} / ${item.maximum} · ${submission.feedback ?? ''}',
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
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(kindLabel(l, item.kind))),
      body: SafeArea(
        child: CampusPage(
          title: item.title,
          subtitle:
              '${l.learnMeeting} ${item.meeting} · ${item.published ? _date(l, item.updated) : l.learnDraft}',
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
                        final launch = ref.read(learningLauncherProvider);
                        try {
                          if (!await launch(item.url!) && mounted) {
                            _message(l.actionFailed);
                          }
                        } catch (_) {
                          if (mounted) _message(l.actionFailed);
                        }
                      },
                      child: Text(item.url.toString()),
                    ),
                  if (item.kind == LearningKind.material && !repo.teacher)
                    FilledButton(
                      onPressed: studied || busy
                          ? null
                          : () => _act(l, repo, () => repo.mark(item)),
                      child: Text(studied ? l.learnStudied : l.learnMark),
                    ),
                  if (assignment)
                    Text('${l.learnDeadline} · ${_date(l, item.deadline!)}'),
                ],
              ),
            ),
            if (assignment && repo.teacher) ...[
              SectionTitle(l.learnRoster),
              roster(),
            ],
            if (assignment && !repo.teacher) ...[
              SectionTitle(l.learnSubmit),
              StatusChip(status(own)),
              if (own != null) ...[
                file(own.file),
                Text(_date(l, own.time)),
                if (own.score != null)
                  Text(
                    '${l.learnScore} ${own.score} / ${item.maximum}\n${l.learnFeedback} · ${own.feedback ?? ''}',
                  ),
              ],
              if (!pastDeadline && own?.score == null) ...[
                if (repo.simulated) Text(l.learnMockFile),
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          try {
                            final f = await ref.read(learningPickerProvider)(
                              storage,
                            );
                            if (f != null && mounted) {
                              setState(() => selected = f);
                            }
                          } catch (e) {
                            if (mounted) _message(learningMessage(l, e, repo));
                          }
                        },
                  child: Text(l.learnAttachment),
                ),
                if (selected != null) Text(storage.describe(selected!.file)),
                FilledButton(
                  onPressed: selected == null || busy
                      ? null
                      : () => _act(l, repo, () async {
                          await repo.submit(item, selected!);
                          if (mounted) setState(() => selected = null);
                        }),
                  child: busy
                      ? learningBusy
                      : Text(own == null ? l.learnSubmit : l.learnReplace),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
