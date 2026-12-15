import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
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
Future<LearningFile?> chooseLearningFile(LearningStorage storage) async {
  final file = await openFile();
  return file == null ? null : storage.stage(file.name, await file.length());
}

class LearningEditor extends StatefulWidget {
  const LearningEditor(
    this.course,
    this.kind,
    this.repo,
    this.storage, {
    super.key,
    this.original,
  });
  final LearningClass course;
  final LearningKind kind;
  final LearningRepository repo;
  final LearningStorage storage;
  final LearningItem? original;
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
  late LearningFile? attachment = widget.original?.attachment;
  bool error = false;
  @override
  void dispose() {
    for (final c in [title, body, url, maximum]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
              decoration: InputDecoration(labelText: l.learnTitle),
            ),
            TextField(
              controller: body,
              minLines: 2,
              maxLines: 5,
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
                onPressed: () async {
                  try {
                    final file = await chooseLearningFile(widget.storage);
                    if (file != null && mounted) {
                      setState(() => attachment = file);
                    }
                  } catch (_) {
                    if (mounted) setState(() => error = true);
                  }
                },
              ),
              if (attachment != null)
                Text(widget.storage.describe(attachment!)),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(published ? l.learnPublish : l.learnDraft),
              value: published,
              onChanged: (v) => setState(() => published = v),
            ),
            if (error)
              Text(
                l.learnError,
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
        FilledButton(
          onPressed: () {
            try {
              final external =
                  format == MaterialKind.link || format == MaterialKind.video;
              widget.repo.save(
                LearningItem(
                  id: widget.original?.id ?? '',
                  classId: widget.course.id,
                  kind: widget.kind,
                  meeting: meeting,
                  title: title.text,
                  body: body.text,
                  updated: widget.repo.now(),
                  format: format,
                  attachment: attachment,
                  published: published,
                  url: external ? Uri.tryParse(url.text.trim()) : null,
                  deadline: widget.kind == LearningKind.assignment
                      ? deadline
                      : null,
                  maximum: double.tryParse(maximum.text) ?? double.nan,
                ),
              );
              Navigator.pop(context, true);
            } on LearningIssue {
              setState(() => error = true);
            }
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
