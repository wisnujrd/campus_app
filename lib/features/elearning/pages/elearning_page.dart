import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/providers/academic_providers.dart';
import '../../dashboard/providers/dashboard_provider.dart';

/// Read-only course browser. Only existing material metadata is available.
class ElearningPage extends ConsumerStatefulWidget {
  const ElearningPage({super.key});

  @override
  ConsumerState<ElearningPage> createState() => _ElearningPageState();
}

class _ElearningPageState extends ConsumerState<ElearningPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final summary = ref.watch(studentSummaryProvider).asData?.value;
    return AcademicView((data) {
      final courses = data.enrolled
          .where(
            (course) => '${course.code} ${course.name} ${course.lecturer}'
                .toLowerCase()
                .contains(_query),
          )
          .toList();
      final material = summary?.materialTitle;
      final showMaterial =
          material != null && material.toLowerCase().contains(_query);
      return CampusPage(
        title: l.elearning,
        subtitle: '${l.classes} · ${data.enrolled.length}',
        children: [
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: l.searchLibrary,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          if (showMaterial) ...[
            SectionTitle(l.latest),
            AppCard(
              color: Theme.of(
                context,
              ).colorScheme.primaryContainer.withValues(alpha: .55),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const ServiceIcon(Icons.picture_as_pdf_outlined),
                title: Text(material),
                subtitle: Text(summary!.materialInfo),
              ),
            ),
          ],
          if (courses.isNotEmpty) SectionTitle(l.classes),
          CardGrid(
            children: [
              for (final course in courses)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const ServiceIcon(Icons.menu_book_outlined),
                      title: Text(
                        '${course.name} (${course.credits} ${l.credits})',
                      ),
                      subtitle: Text('${course.code} · ${course.lecturer}'),
                    ),
                  ),
                ),
            ],
          ),
          if (!showMaterial && courses.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(_query.isEmpty ? l.noClass : l.noMatches),
            ),
        ],
      );
    });
  }
}
