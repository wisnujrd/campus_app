import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/supabase_academic_repository.dart';
import '../../classes/pages/assignment_list.dart';
import '../../classes/repositories/assignment_repository.dart';
import '../repositories/supabase_academic_admin_repository.dart';

class AdminClassDirectory extends ConsumerStatefulWidget {
  const AdminClassDirectory({
    super.key,
    required this.create,
    required this.edit,
    required this.assign,
    required this.editMeeting,
    required this.remove,
  });

  final VoidCallback? create;
  final ValueChanged<AcademicRow> edit, assign, editMeeting, remove;

  @override
  ConsumerState<AdminClassDirectory> createState() =>
      _AdminClassDirectoryState();
}

class _AdminClassDirectoryState extends ConsumerState<AdminClassDirectory> {
  String _search = '';
  bool _unassigned = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final classes = ref.watch(classDirectoryProvider);
    final assignments = ref.watch(assignmentsProvider);
    final states = assignments.value ?? const <AcademicRow>[];
    final current = <String, AcademicRow>{};
    for (final row in states) {
      if (row['status'] != 'rejection_approved') {
        current.putIfAbsent(row['class_id'] as String, () => row);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: widget.create,
            icon: const Icon(Icons.add),
            label: Text(l.plannerCreate),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: l.plannerSearch,
          ),
          onChanged: (value) =>
              setState(() => _search = value.trim().toLowerCase()),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            label: Text(l.assignmentUnassigned),
            selected: _unassigned,
            onSelected: (value) => setState(() => _unassigned = value),
          ),
        ),
        if (assignments.isLoading) const LinearProgressIndicator(),
        if (assignments.hasError)
          TextButton(
            onPressed: () => ref.invalidate(assignmentsProvider),
            child: Text(l.accountRefresh),
          ),
        classes.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(classDirectoryProvider),
            child: Text(l.accountRefresh),
          ),
          data: (rows) {
            final selected = rows.where((row) {
              final name =
                  "${row['courses']?['name']} ${row['courses']?['code']} ${row['section']} ${row['semesters']?['code']}";
              return name.toLowerCase().contains(_search) &&
                  (!_unassigned || !current.containsKey(row['id']));
            });
            if (selected.isEmpty) return Text(l.noAcademicRecords);
            return Column(
              children: [
                for (final row in selected)
                  _ClassCard(
                    row,
                    assignment: current[row['id']],
                    assignmentReady: assignments.hasValue,
                    edit: () => widget.edit(row),
                    assign: () => widget.assign(row),
                    editMeeting: widget.editMeeting,
                    remove: () => widget.remove(row),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ClassCard extends ConsumerWidget {
  const _ClassCard(
    this.row, {
    required this.assignment,
    required this.assignmentReady,
    required this.edit,
    required this.assign,
    required this.editMeeting,
    required this.remove,
  });

  final AcademicRow row;
  final AcademicRow? assignment;
  final bool assignmentReady;
  final VoidCallback edit, assign, remove;
  final ValueChanged<AcademicRow> editMeeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = row['id'] as String;
    final meetings = (row['class_meetings'] as List).cast<AcademicRow>()
      ..sort((a, b) => (a['number'] as int).compareTo(b['number'] as int));
    final scheduled = row['class_schedules'] as List;
    final enrollment =
        (row['class_enrollments'] as List).firstOrNull?['count'] ?? 0;
    final accepted = assignment?['status'] == 'accepted';
    return AppCard(
      child: ExpansionTile(
        key: PageStorageKey(id),
        title: Text("${row['courses']?['name']} · ${row['section']}"),
        subtitle: Text(
          "${row['semesters']?['code']} · $enrollment/${row['capacity']} · ${l.meetingCount} ${meetings.length}\n"
          "${assignmentStatus(l, assignment?['status'])}${accepted ? " · ${assignment?['lecturer']}" : ''}",
        ),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(accepted ? l.plannerKrsReady : l.plannerKrsWaiting),
              if (assignmentReady &&
                  assignment == null &&
                  meetings.any((m) => m['meeting_date'] != null))
                FilledButton(onPressed: assign, child: Text(l.assignmentTitle)),
              OutlinedButton(onPressed: edit, child: Text(l.accountEdit)),
              if (meetings.isEmpty && assignment == null)
                TextButton(onPressed: remove, child: Text(l.remove)),
            ],
          ),
          ExpansionTile(
            title: Text(l.schedule),
            children: [
              for (final slot in scheduled)
                ListTile(
                  title: Text(
                    "${slot['starts_at']}–${slot['ends_at']} · ${slot['rooms']?['name'] ?? ''}",
                  ),
                ),
              for (final meeting in meetings)
                ListTile(
                  title: Text(
                    "${l.attMeeting} ${meeting['number']} · ${meeting['topic']}",
                  ),
                  subtitle: Text(
                    "${meeting['meeting_date'] ?? l.attUnplanned}\n${meeting['description']}",
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: l.accountEdit,
                    onPressed: () => editMeeting(meeting),
                  ),
                ),
            ],
          ),
          ExpansionTile(
            title: Text(l.assignmentTitle),
            children: [AssignmentList(admin: true, classId: id)],
          ),
          ExpansionTile(title: Text(l.studentList), children: [_Roster(id)]),
        ],
      ),
    );
  }
}

class _Roster extends ConsumerWidget {
  const _Roster(this.classId);
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref
        .watch(adminClassRosterProvider(classId))
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(adminClassRosterProvider(classId)),
            child: Text(l.accountRefresh),
          ),
          data: (rows) => rows.isEmpty
              ? Text(l.noAcademicRecords)
              : Column(
                  children: [
                    for (final row in rows)
                      ListTile(
                        title: Text(
                          row['students']?['profiles']?['full_name']
                                  ?.toString() ??
                              '',
                        ),
                        subtitle: Text(
                          row['students']?['nim']?.toString() ?? '',
                        ),
                      ),
                  ],
                ),
        );
  }
}
