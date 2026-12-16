import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../../shared/widgets/app_states.dart';
import '../providers/lecturer_providers.dart';
import 'class_detail_page.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(lecturerProvider).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessageView(
            icon: Icons.error_outline,
            message: l.learnUnavailable,
            action: TextButton(
              onPressed: () => ref.invalidate(lecturerProvider),
              child: Text(l.accountRefresh),
            ),
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              BlueBanner(l.classes, subtitle: data.name),
              for (final c in data.classes)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ClassDetailPage(c.info.classId),
                    )),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${c.info.code} ${c.info.name}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                '${c.students.length} ${l.studentList}, ${c.info.credits} ${l.credits}'),
                          ],
                        ),
                      ),
                      if (c.published) StatusChip(l.published),
                      const Icon(Icons.chevron_right),
                    ]),
                  ),
                ),
            ],
          ),
        );
  }
}
