import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../repositories/supabase_academic_admin_repository.dart';

class BackendPlansPage extends ConsumerWidget {
  const BackendPlansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    String status(String code) => switch (code) {
      'approved' => l.approved,
      'rejected' => l.rejected,
      'revision_required' => l.revision,
      _ => l.submitted,
    };
    return ref
        .watch(academicAdminPlansProvider)
        .when(
          loading: () => const LoadingView(),
          error: (_, _) => MessageView(
            icon: Icons.error_outline,
            message: l.adminError,
            action: TextButton(
              onPressed: () => ref.invalidate(academicAdminPlansProvider),
              child: Text(l.accountRefresh),
            ),
          ),
          data: (plans) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(academicAdminPlansProvider);
              await ref.read(academicAdminPlansProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                SectionTitle(l.studyPlan),
                if (plans.isEmpty) Text(l.noAcademicRecords),
                for (final plan in plans)
                  AppCard(
                    child: ExpansionTile(
                      title: Text(
                        plan['students']['profiles']['full_name'] as String,
                      ),
                      subtitle: Text(
                        '${plan['students']['nim']} · ${plan['semesters']['code']} · ${status(plan['status'] as String)}',
                      ),
                      children: [
                        for (final item
                            in plan['study_plan_items'] as List<dynamic>)
                          ListTile(
                            title: Text(
                              item['course_classes']['courses']['name']
                                  as String,
                            ),
                            subtitle: Text(
                              '${item['course_classes']['courses']['code']} · ${item['course_classes']['section']}',
                            ),
                            trailing: Text(
                              '${item['course_classes']['courses']['credits']} ${l.credits}',
                            ),
                          ),
                        for (final decision
                            in plan['study_plan_approvals'] as List<dynamic>)
                          ListTile(
                            title: Text(status(decision['decision'] as String)),
                            subtitle: Text(decision['note'] as String),
                          ),
                        if (plan['status'] == 'submitted')
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final decision in [
                                'approved',
                                'revision_required',
                                'rejected',
                              ])
                                OutlinedButton(
                                  onPressed: () async {
                                    var note = '';
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (dialog) => AlertDialog(
                                        title: Text(status(decision)),
                                        content: TextField(
                                          decoration: InputDecoration(
                                            labelText: l.letterNote,
                                          ),
                                          onChanged: (value) => note = value,
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(dialog),
                                            child: Text(l.cancel),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.pop(dialog, true),
                                            child: Text(l.accountSave),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true || !context.mounted) {
                                      return;
                                    }
                                    try {
                                      await ref
                                          .read(academicAdminRepositoryProvider)
                                          .decide(
                                            plan['id'] as String,
                                            decision,
                                            note,
                                          );
                                      if (context.mounted) {
                                        ref.invalidate(
                                          academicAdminPlansProvider,
                                        );
                                        ref.invalidate(
                                          academicAdminOverviewProvider,
                                        );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text(l.adminError)),
                                        );
                                      }
                                    }
                                  },
                                  child: Text(status(decision)),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
  }
}
