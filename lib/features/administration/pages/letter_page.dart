import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../elearning/pages/learning_editor.dart';
import '../../elearning/models/learning.dart';
import '../../elearning/providers/learning_providers.dart';
import '../../notifications/providers/campus_services.dart';
import '../models/letter.dart';
import '../repositories/supabase_letter_repository.dart';

String letterStatus(AppLocalizations l, LetterStatus status) =>
    switch (status) {
      LetterStatus.draft => l.learnDraft,
      LetterStatus.submitted => l.letterSubmitted,
      LetterStatus.review => l.letterReview,
      LetterStatus.revision => l.letterRevision,
      LetterStatus.approved => l.letterApprove,
      LetterStatus.rejected => l.letterReject,
      LetterStatus.issued => l.letterIssued,
      LetterStatus.cancelled => l.letterCancelled,
    };

/// A short reference for a request. Server ids are UUIDs, too long to read;
/// the tail is random in generated ids and distinct in the seed ones.
String letterReference(String id) =>
    id.length > 12 ? id.substring(id.length - 8).toUpperCase() : id;
(String, String) letterService(AppLocalizations l, LetterType type) =>
    switch (type) {
      LetterType.active => (l.letterActive, l.letterActiveHelp),
      LetterType.internship => (l.letterInternship, l.letterInternshipHelp),
      LetterType.scholarship => (l.letterScholarship, l.letterScholarshipHelp),
    };

class LetterPage extends ConsumerStatefulWidget {
  const LetterPage({super.key, this.reference});
  final String? reference;
  @override
  ConsumerState<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState extends ConsumerState<LetterPage> {
  LetterStatus? filter;
  String query = '';
  String? selected;
  bool handled = false;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(letterRepositoryProvider);
    if (repo == null && !ref.watch(campusServicesDemo)) {
      return const NotConnectedView();
    }
    final letters = ref.watch(letterListProvider);
    if (letters.hasError && !letters.hasValue) {
      return ErrorStateView(
        error: letters.error!,
        onRetry: () => ref.invalidate(letterListProvider),
      );
    }
    final rows = letters.value;
    if (rows == null) return const LoadingView();
    final role = ref.watch(sessionProvider);
    final admin = role == UserRole.admin;
    final profile = ref.watch(currentProfileProvider);
    final date = DateFormat.yMMMd(l.localeName).add_Hm();
    void toast(String message) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    if (!handled && widget.reference != null) {
      handled = true;
      if (rows.any((r) => r.id == widget.reference)) {
        selected = widget.reference;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) toast(l.noticeMissing);
        });
      }
    }
    Future<void> mutate(Future<void> Function() action) async {
      var done = false;
      try {
        await action();
        done = true;
      } catch (_) {}
      if (!mounted) return;
      // A refusal may mean the request changed elsewhere, so reload either way.
      ref.invalidate(letterListProvider);
      toast(done ? l.learnDone : l.letterError);
    }

    Future<void> edit(LetterType type, [LetterRequest? old]) async {
      if (repo == null) return;
      final String nim;
      try {
        nim = await repo.studentNumber();
      } catch (_) {
        if (context.mounted) toast(l.letterError);
        return;
      }
      if (!context.mounted) return;
      var purpose = old?.purpose ?? '';
      var extra = old?.extra ?? '';
      var attachment = old?.attachment;
      LearningAttachment? attachmentUpload;
      final storage = ref.read(learningStorageProvider);
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) {
            Future<void> save(bool submit) async {
              if (submit) {
                final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (dialog) => AlertDialog(
                    title: Text(l.letterConfirm),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: Text(l.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: Text(l.letterSend),
                      ),
                    ],
                  ),
                );
                if (ok != true || !ctx.mounted) return;
              }
              await mutate(() async {
                final result = await repo.save(
                  type,
                  purpose,
                  extra,
                  attachment,
                  id: old?.id,
                  submit: submit,
                  upload: attachmentUpload,
                );
                selected = result.id;
                if (ctx.mounted) Navigator.pop(ctx);
              });
            }

            return AlertDialog(
              scrollable: true,
              title: Text(letterService(l, type).$1),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${profile?.fullName ?? ''} · $nim'),
                    Text(letterService(l, type).$2),
                    TextFormField(
                      initialValue: purpose,
                      maxLength: 500,
                      decoration: InputDecoration(labelText: l.letterPurpose),
                      onChanged: (v) => purpose = v,
                    ),
                    TextFormField(
                      initialValue: extra,
                      maxLength: 500,
                      decoration: InputDecoration(labelText: l.letterExtra),
                      onChanged: (v) => extra = v,
                    ),
                    if (repo.attachments)
                      TextButton(
                        onPressed: () async {
                          try {
                            final file = await pickLearningFile(storage);
                            if (file != null && ctx.mounted) {
                              refresh(() {
                                attachmentUpload = file;
                                attachment = (name: file.name, size: file.size);
                              });
                            }
                          } catch (_) {
                            if (mounted) toast(l.letterError);
                          }
                        },
                        child: Text(l.learnAttachment),
                      ),
                    if (attachment != null) Text(storage.describe(attachment!)),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l.cancel),
                ),
                TextButton(
                  onPressed: () => save(false),
                  child: Text(l.learnDraft),
                ),
                FilledButton(
                  onPressed: () => save(true),
                  child: Text(l.letterSend),
                ),
              ],
            );
          },
        ),
      );
    }

    Future<void> transition(LetterRequest row, LetterStatus status) async {
      var note = '';
      LearningAttachment? upload;
      if (status == LetterStatus.issued && repo is SupabaseLetterRepository) {
        try {
          upload = await pickLearningFile(
            ref.read(learningStorageProvider),
          );
        } catch (_) {
          if (mounted) toast(l.letterError);
          return;
        }
        if (!context.mounted) return;
        if (upload == null) return;
      }
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(letterStatus(l, status)),
          content: admin
              ? TextField(
                  onChanged: (v) => note = v,
                  decoration: InputDecoration(labelText: l.letterNote),
                )
              : null,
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
      if (ok == true && mounted) {
        await mutate(
          () => repo!.transition(row.id, status, note: note, upload: upload),
        );
      }
    }

    final filtered = rows
        .where(
          (r) =>
              (filter == null || r.status == filter) &&
              '${r.name} ${r.nim} ${r.id}'.toLowerCase().contains(query),
        )
        .toList();
    final current = rows.where((r) => r.id == selected).firstOrNull;
    return CampusPage(
      title: l.administration,
      subtitle: admin ? l.letterReview : null,
      children: [
        if (repo != null && role == UserRole.student)
          CardGrid(
            children: [
              for (final type in LetterType.values)
                AppCard(
                  onTap: () => edit(type),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const ServiceIcon(Icons.description_outlined),
                    title: Text(letterService(l, type).$1),
                    subtitle: Text(letterService(l, type).$2),
                  ),
                ),
            ],
          ),
        SectionTitle(l.letterHistory),
        if (admin)
          TextField(
            decoration: InputDecoration(labelText: l.adminFilter),
            onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
          ),
        DropdownButton<LetterStatus?>(
          value: filter,
          items: [
            DropdownMenuItem(value: null, child: Text(l.noticeAll)),
            for (final status in LetterStatus.values)
              DropdownMenuItem(
                value: status,
                child: Text(letterStatus(l, status)),
              ),
          ],
          onChanged: (status) => setState(() => filter = status),
        ),
        if (filtered.isEmpty) Text(l.letterEmpty),
        for (final row in filtered)
          AppCard(
            onTap: () => setState(() => selected = row.id),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(letterService(l, row.type).$1),
              subtitle: Text(
                '${letterReference(row.id)} · ${date.format(row.steps.first.time)}',
              ),
              trailing: StatusChip(letterStatus(l, row.status)),
            ),
          ),
        if (current != null) ...[
          SectionTitle(
            '${letterReference(current.id)} · ${letterService(l, current.type).$1}',
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${current.name} · ${current.nim} · ${current.program}'),
                Text(current.purpose),
                Text(current.extra),
                if (current.attachment != null)
                  TextButton.icon(
                    icon: const Icon(Icons.attach_file),
                    label: Text(current.attachment!.name),
                    onPressed: current.attachmentId == null
                        ? null
                        : () async {
                            try {
                              final url = await repo!.fileUrl(
                                current.attachmentId!,
                              );
                              if (url == null ||
                                  !await launchUrl(Uri.parse(url))) {
                                throw StateError('download failed');
                              }
                            } catch (_) {
                              if (context.mounted) toast(l.letterError);
                            }
                          },
                  ),
                for (final step in current.steps)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.radio_button_checked),
                    title: Text(letterStatus(l, step.status)),
                    subtitle: Text(
                      '${date.format(step.time)}${step.note.isEmpty ? '' : '\n${step.note}'}',
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (!admin &&
                        [
                          LetterStatus.draft,
                          LetterStatus.revision,
                        ].contains(current.status))
                      TextButton(
                        onPressed: () => edit(current.type, current),
                        child: Text(l.learnEdit),
                      ),
                    for (final status
                        in (admin
                            ? switch (current.status) {
                                LetterStatus.submitted => [LetterStatus.review],
                                LetterStatus.review => [
                                  LetterStatus.revision,
                                  LetterStatus.approved,
                                  LetterStatus.rejected,
                                ],
                                LetterStatus.approved => [LetterStatus.issued],
                                _ => <LetterStatus>[],
                              }
                            : [
                                if ([
                                  LetterStatus.draft,
                                  LetterStatus.submitted,
                                  LetterStatus.revision,
                                ].contains(current.status))
                                  LetterStatus.cancelled,
                              ]))
                      OutlinedButton(
                        onPressed: () => transition(current, status),
                        child: Text(letterStatus(l, status)),
                      ),
                    if (current.status == LetterStatus.issued)
                      FilledButton(
                        onPressed: () async {
                          try {
                            final number = await repo!.document(current.id);
                            if (!context.mounted) return;
                            await showDialog<void>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                scrollable: true,
                                title: Text(l.letterDemo),
                                content: SelectableText(
                                  'KampusOne\n${letterService(l, current.type).$1}\n$number\n'
                                  '${current.name} · ${current.nim}\n${current.program}\n${current.purpose}\n${current.extra}\n${date.format(current.steps.last.time)}',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(
                                      MaterialLocalizations.of(
                                        ctx,
                                      ).closeButtonLabel,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          } catch (_) {
                            if (context.mounted) toast(l.letterError);
                          }
                        },
                        child: Text(l.letterDocument),
                      ),
                    if (current.issuedAttachmentId != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('PDF'),
                        onPressed: () async {
                          try {
                            final url = await repo!.fileUrl(
                              current.issuedAttachmentId!,
                            );
                            if (url == null ||
                                !await launchUrl(Uri.parse(url))) {
                              throw StateError('download failed');
                            }
                          } catch (_) {
                            if (context.mounted) toast(l.letterError);
                          }
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
