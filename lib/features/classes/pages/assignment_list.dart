import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../repositories/assignment_repository.dart';
import '../providers/lecturer_providers.dart';
import '../../academic/repositories/meeting_repository.dart';

String assignmentStatus(AppLocalizations l, Object? status) => switch (status) {
  'pending' => l.assignmentPending,
  'accepted' => l.assignmentAccepted,
  'rejection_requested' => l.assignmentRejected,
  'rejection_approved' => l.assignmentApproved,
  'reconsider' => l.assignmentReconsider,
  _ => l.assignmentUnassigned,
};

class AssignmentList extends ConsumerWidget {
  const AssignmentList({super.key, this.admin = false, this.classId});
  final String? classId;
  final bool admin;

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    String action,
    String id,
    String label,
  ) async {
    final l = AppLocalizations.of(context);
    var note = '';
    final required = action == 'reject';
    final form = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(label),
        content: Form(
          key: form,
          child: TextFormField(
            onChanged: (value) => note = value.trim(),
            maxLength: 1000,
            decoration: InputDecoration(labelText: l.assignmentReason),
            validator: (value) =>
                required && note.isEmpty ? l.assignmentReason : null,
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
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(assignmentRepositoryProvider)
          .change(action, id, note: note);
      if (context.mounted) {
        ref.invalidate(assignmentsProvider);
        ref.invalidate(lecturerProvider);
        ref.invalidate(plannedMeetingsProvider);
      }
    } on PostgrestException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message == 'lecturer_schedule_conflict'
                  ? l.assignmentConflict
                  : l.adminError,
            ),
          ),
        );
      }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.assignmentTitle),
        ref
            .watch(assignmentsProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(assignmentsProvider),
                child: Text(l.accountRefresh),
              ),
              data: (rows) => Column(
                children: [
                  if (rows.isEmpty) Text(l.noAcademicRecords),
                  for (final row in rows.where(
                    (row) => classId == null || row['class_id'] == classId,
                  ))
                    AppCard(
                      child: ExpansionTile(
                        title: Text("${row['course']} - ${row['section']}"),
                        subtitle: Text(
                          "${row['lecturer']} · ${assignmentStatus(l, row['status'])}",
                        ),
                        children: [
                          Text(
                            "${row['semester']} · ${l.academicField('capacity')} ${row['capacity']} · ${l.meetingCount} ${(row['meetings'] as List).length}",
                          ),
                          for (final m
                              in (row['meetings'] as List).cast<AcademicRow>())
                            ListTile(
                              title: Text(
                                "${l.attMeeting} ${m['number']} · ${m['topic']}",
                              ),
                              subtitle: Text(
                                "${m['meeting_date'] ?? '-'} ${m['starts_at'] ?? ''}–${m['ends_at'] ?? ''} ${m['room'] ?? ''}\n${m['description']}",
                              ),
                            ),
                          for (final event
                              in (row['events'] as List).cast<AcademicRow>())
                            ListTile(
                              title: Text(assignmentStatus(l, event['status'])),
                              subtitle: Text(
                                "${event['created_at']}\n${event['note']}",
                              ),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (!admin &&
                                  [
                                    'pending',
                                    'reconsider',
                                  ].contains(row['status'])) ...[
                                FilledButton(
                                  onPressed: () => _change(
                                    context,
                                    ref,
                                    'accept',
                                    row['id'] as String,
                                    l.assignmentAccept,
                                  ),
                                  child: Text(l.assignmentAccept),
                                ),
                                OutlinedButton(
                                  onPressed: () => _change(
                                    context,
                                    ref,
                                    'reject',
                                    row['id'] as String,
                                    l.assignmentReject,
                                  ),
                                  child: Text(l.assignmentReject),
                                ),
                              ],
                              if (admin &&
                                  row['status'] == 'rejection_requested') ...[
                                FilledButton(
                                  onPressed: () => _change(
                                    context,
                                    ref,
                                    'approve_rejection',
                                    row['id'] as String,
                                    l.assignmentApprove,
                                  ),
                                  child: Text(l.assignmentApprove),
                                ),
                                OutlinedButton(
                                  onPressed: () => _change(
                                    context,
                                    ref,
                                    'return_rejection',
                                    row['id'] as String,
                                    l.assignmentReturn,
                                  ),
                                  child: Text(l.assignmentReturn),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
