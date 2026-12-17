import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../models/learning.dart';
import '../repositories/learning_repository.dart';
import '../services/learning_storage.dart';

String kindLabel(AppLocalizations l, LearningKind kind) => switch (kind) {
  LearningKind.material => l.learnMaterial,
  LearningKind.assignment => l.learnTask,
  LearningKind.announcement => l.learnAnnouncement,
};
String formatLabel(AppLocalizations l, MaterialKind kind) => switch (kind) {
  MaterialKind.text => l.learnText,
  MaterialKind.document => l.learnDocument,
  MaterialKind.link => l.learnLink,
  MaterialKind.video => l.learnVideo,
};

/// A picked file's name and size, for letters.
Future<LearningFile?> chooseLearningFile(LearningStorage storage) async {
  final file = await openFile();
  return file == null ? null : storage.stage(file.name, await file.length());
}

/// A picked file for an item or a submission. Its bytes are read only when
/// it is uploaded.
Future<LearningAttachment?> pickLearningFile(LearningStorage storage) async {
  final file = await openFile();
  if (file == null) return null;
  final checked = storage.stage(file.name, await file.length());
  return LearningAttachment(checked.name, checked.size, read: file.readAsBytes);
}

/// The message for a failed e-learning action. Exception text is never
/// shown.
String learningMessage(
  AppLocalizations l,
  Object error,
  LearningRepository repo,
) => switch (error) {
  LearningIssue.deadline => l.learnLate,
  LearningIssue.graded => l.learnLocked,
  LearningIssue.inUse => l.learnInUse,
  LearningIssue.file => l.learnFileRule,
  LearningIssue() => repo.simulated ? l.learnError : l.learnCheck,
  _ => l.actionFailed,
};

/// Spinner shown in a button while its action runs.
const learningBusy = SizedBox.square(
  dimension: 16,
  child: CircularProgressIndicator(strokeWidth: 2),
);

class LearningEditor extends StatefulWidget {
  const LearningEditor(
    this.course,
    this.kind,
    this.repo, {
    super.key,
    this.original,
    this.pick = pickLearningFile,
  });
  final LearningClass course;
  final LearningKind kind;
  final LearningRepository repo;
  final LearningItem? original;
  final Future<LearningAttachment?> Function(LearningStorage) pick;
  @override
  State<LearningEditor> createState() => _LearningEditorState();
}

class _LearningEditorState extends State<LearningEditor> {
  late final title = TextEditingController(text: widget.original?.title);
  late final body = TextEditingController(text: widget.original?.body);
  late final url = TextEditingController(
    text: widget.original?.url?.toString(),
  );
  late final maximum = TextEditingController(
    text: (widget.original?.maximum ?? 100).toString(),
  );
  late int meeting = widget.original?.meeting ?? 1;
  late DateTime deadline =
      widget.original?.deadline ??
      widget.repo.now().add(const Duration(days: 7));
  late bool published = widget.original?.published ?? true;
  late MaterialKind format = widget.original?.format ?? MaterialKind.text;
  late LearningAttachment? attachment = widget.original?.attachment;
  String? error;
  bool busy = false;
  @override
  void dispose() {
    for (final c in [title, body, url, maximum]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppLocalizations l) async {
    final external =
        format == MaterialKind.link || format == MaterialKind.video;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repo.save(
        LearningItem(
          id: widget.original?.id ?? '',
          classId: widget.course.id,
          kind: widget.kind,
          meeting: meeting,
          title: title.text,
          body: body.text,
          updated: widget.repo.now(),
          format: format,
          attachment: widget.kind == LearningKind.announcement
              ? null
              : attachment,
          published: published,
          url: external ? Uri.tryParse(url.text.trim()) : null,
          deadline: widget.kind == LearningKind.assignment ? deadline : null,
          maximum: double.tryParse(maximum.text) ?? double.nan,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = learningMessage(l, e, widget.repo);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final storage = widget.repo.storage;
    return AlertDialog(
      scrollable: true,
      title: Text(kindLabel(l, widget.kind)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              decoration: InputDecoration(labelText: l.learnTitle),
            ),
            TextField(
              controller: body,
              minLines: 2,
              maxLines: 5,
              inputFormatters: [LengthLimitingTextInputFormatter(10000)],
              decoration: InputDecoration(labelText: l.learnBody),
            ),
            DropdownButtonFormField<int>(
              initialValue: meeting,
              decoration: InputDecoration(labelText: l.learnMeeting),
              items: [
                for (var i = 1; i <= 16; i++)
                  DropdownMenuItem(value: i, child: Text('$i')),
              ],
              onChanged: (v) => meeting = v ?? 1,
            ),
            if (widget.kind == LearningKind.material) ...[
              DropdownButtonFormField<MaterialKind>(
                initialValue: format,
                decoration: InputDecoration(labelText: l.learnMaterial),
                items: [
                  for (final f in MaterialKind.values)
                    DropdownMenuItem(value: f, child: Text(formatLabel(l, f))),
                ],
                onChanged: (v) =>
                    setState(() => format = v ?? MaterialKind.text),
              ),
              if (format == MaterialKind.link || format == MaterialKind.video)
                TextField(
                  controller: url,
                  inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                  decoration: InputDecoration(labelText: l.learnLink),
                ),
            ],
            if (widget.kind == LearningKind.assignment) ...[
              TextField(
                controller: maximum,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.learnMaximum),
              ),
              TextButton(
                onPressed: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: deadline,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (selected == null || !context.mounted) return;
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(deadline),
                  );
                  if (time != null && mounted) {
                    setState(
                      () => deadline = DateTime(
                        selected.year,
                        selected.month,
                        selected.day,
                        time.hour,
                        time.minute,
                      ),
                    );
                  }
                },
                child: Text(
                  '${l.learnDeadline} · ${DateFormat.yMMMd(l.localeName).add_Hm().format(deadline)}',
                ),
              ),
            ],
            if (widget.kind != LearningKind.announcement) ...[
              TextButton.icon(
                icon: const Icon(Icons.attach_file),
                label: Text(l.learnAttachment),
                onPressed: busy
                    ? null
                    : () async {
                        try {
                          final file = await widget.pick(storage);
                          if (file != null && mounted) {
                            setState(() {
                              attachment = file;
                              error = null;
                            });
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(
                              () => error = learningMessage(l, e, widget.repo),
                            );
                          }
                        }
                      },
              ),
              if (attachment != null) Text(storage.describe(attachment!.file)),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(published ? l.learnPublish : l.learnDraft),
              value: published,
              onChanged: (v) => setState(() => published = v),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: busy ? null : () => _save(l),
          child: busy ? learningBusy : Text(l.save),
        ),
      ],
    );
  }
}
