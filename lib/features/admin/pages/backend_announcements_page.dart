import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../models/admin_models.dart';
import '../providers/announcement_providers.dart';
import '../repositories/supabase_announcement_admin_repository.dart';

class BackendAnnouncementsPage extends ConsumerWidget {
  const BackendAnnouncementsPage({super.key});

  Future<void> _publish(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(announcementAdminRepositoryProvider);
    if (repo == null) return;
    var title = '';
    var body = '';
    var target = 'student';
    String? error;
    var busy = false;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, refresh) => AlertDialog(
          scrollable: true,
          title: Text(l.adminAnnouncements),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  enabled: !busy,
                  decoration: InputDecoration(labelText: l.learnTitle),
                  onChanged: (value) => title = value,
                ),
                TextFormField(
                  enabled: !busy,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: l.learnBody),
                  onChanged: (value) => body = value,
                ),
                DropdownButtonFormField<String>(
                  initialValue: target,
                  decoration: InputDecoration(labelText: l.adminTarget),
                  items: [
                    DropdownMenuItem(value: 'student', child: Text(l.student)),
                    DropdownMenuItem(
                      value: 'lecturer',
                      child: Text(l.lecturer),
                    ),
                    DropdownMenuItem(value: 'admin', child: Text(l.admin)),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => refresh(() => target = value ?? 'student'),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(dialog).colorScheme.error),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialog),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      refresh(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await repo.publish(title, body, target);
                        if (dialog.mounted) Navigator.pop(dialog, true);
                      } on AdminIssue {
                        if (dialog.mounted) {
                          refresh(() {
                            busy = false;
                            error = l.adminError;
                          });
                        }
                      } catch (_) {
                        if (dialog.mounted) {
                          refresh(() {
                            busy = false;
                            error = l.adminError;
                          });
                        }
                      }
                    },
              child: Text(l.learnPublish),
            ),
          ],
        ),
      ),
    );
    if (saved == true) ref.invalidate(adminAnnouncementsProvider);
  }

  Future<void> _withdraw(
    BuildContext context,
    WidgetRef ref,
    AdminNoticeRow row,
  ) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(announcementAdminRepositoryProvider);
    if (repo == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(row.title),
        content: Text(l.learnDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.learnDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repo.withdraw(row.id);
      ref.invalidate(adminAnnouncementsProvider);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.adminError)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(adminAnnouncementsProvider);
    final date = DateFormat.yMMMd(l.localeName).add_Hm();
    return value.when(
      loading: () => const LoadingView(),
      error: (_, _) => MessageView(
        icon: Icons.error_outline,
        message: l.adminError,
        action: TextButton(
          onPressed: () => ref.invalidate(adminAnnouncementsProvider),
          child: Text(l.accountRefresh),
        ),
      ),
      data: (rows) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionTitle(l.adminAnnouncements),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => _publish(context, ref),
              icon: const Icon(Icons.campaign_outlined),
              label: Text(l.learnPublish),
            ),
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty) Text(l.learnEmpty),
          for (final row in rows)
            AppCard(
              child: ListTile(
                title: Text(row.title),
                subtitle: Text(
                  '${row.body}\n${row.target} · ${date.format(row.time)}'
                  '${row.withdrawn ? ' · ${l.adminWithdrawn}' : ''}',
                ),
                isThreeLine: true,
                trailing: row.withdrawn
                    ? null
                    : IconButton(
                        tooltip: l.learnDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _withdraw(context, ref, row),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
