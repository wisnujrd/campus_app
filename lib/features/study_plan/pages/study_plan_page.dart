import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/providers/academic_providers.dart';
import '../models/krs_rules.dart';

class StudyPlanPage extends ConsumerStatefulWidget {
  const StudyPlanPage({super.key});
  @override
  ConsumerState<StudyPlanPage> createState() => _StudyPlanPageState();
}

class _StudyPlanPageState extends ConsumerState<StudyPlanPage> {
  String _query = '';
  bool? _required;
  bool _saving = false;

  Future<void> _save(
    Future<void> Function() operation,
    AppLocalizations l,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await operation();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.adminError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submit(AppLocalizations l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(l.submitConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.submit),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _save(ref.read(academicProvider.notifier).submit, l);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String status(String s) => switch (s) {
      'submitted' => l.submitted,
      'approved' => l.approved,
      'revision_required' => l.revision,
      'rejected' => l.rejected,
      _ => l.draft,
    };
    return AcademicView((data) {
      final chosen = data.offered
          .where((c) => data.plannedIds.contains(c.classId))
          .toList();
      final total = chosen.fold(0, (sum, c) => sum + c.credits);
      final passed = data.passedCodes;
      final editable =
          data.planStatus == 'draft' || data.planStatus == 'revision_required';
      final shown = data.offered.where(
        (c) =>
            '${c.code} ${c.name}'.toLowerCase().contains(
              _query.toLowerCase(),
            ) &&
            (_required == null || c.isRequired == _required),
      );
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          BlueBanner(
            '${l.studyPlan} · ${l.profileTerm} ${data.planSemesterId.split('-').last}',
            subtitle:
                '$total / ${data.maxCredits} ${l.credits}, ${status(data.planStatus)}',
          ),
          if (data.planNote.isNotEmpty)
            Text('${l.letterNote} · ${data.planNote}'),
          if (editable) Text(l.autosaved),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l.search,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final (value, label) in [
                (null, l.all),
                (true, l.mandatory),
                (false, l.elective),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _required == value,
                  onSelected: (_) => setState(() => _required = value),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final c in shown)
            () {
              final planned = data.plannedIds.contains(c.classId);
              final issue = planned
                  ? null
                  : krsIssue(c, chosen, passed, data.maxCredits);
              final day = DateFormat.E(
                l.localeName,
              ).format(DateTime(2026, 12, 13 + c.day));
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.code} ${c.name} (${c.credits} ${l.credits})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$day ${c.start} - ${c.end}, ${l.room} ${c.room}\n${c.lecturer}\n${l.seats}: ${c.filled}/${c.capacity}, ${l.prereq}: ${c.prerequisite ?? '-'}',
                      ),
                      if (issue != null)
                        StatusChip(switch (issue) {
                          KrsIssue.full => l.full,
                          KrsIssue.prerequisite => l.noPrereq,
                          KrsIssue.conflict => l.conflict,
                          KrsIssue.credits => l.overLimit,
                        }, color: AppColors.danger),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton(
                          onPressed:
                              !_saving && editable && (planned || issue == null)
                              ? () => _save(
                                  () => ref
                                      .read(academicProvider.notifier)
                                      .setPlanned(c.classId, !planned),
                                  l,
                                )
                              : null,
                          child: Text(planned ? l.remove : l.add),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }(),
          FilledButton(
            onPressed: !_saving && editable && chosen.isNotEmpty
                ? () => _submit(l)
                : null,
            child: Text(l.submit),
          ),
          SectionTitle(l.history),
          for (final h in data.history.reversed)
            ListTile(
              title: Text('${l.profileTerm} ${h.semesterId.split('-').last}'),
              trailing: Text(status(h.status)),
            ),
        ],
      );
    });
  }
}
