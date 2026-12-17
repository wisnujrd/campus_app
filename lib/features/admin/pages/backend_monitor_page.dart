import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/repositories/supabase_academic_repository.dart';

final _monitorProvider = FutureProvider.autoDispose<List<AcademicRow>>((
  ref,
) async {
  ref.watch(sessionProvider);
  return ref
      .watch(supabaseClientProvider)!
      .from('course_classes')
      .select(
        'section,capacity,reserved_seats,courses(code,name),semesters(code),'
        'class_enrollments(students(nim,profiles!students_id_fkey(full_name)))',
      )
      .timeout(SupabaseAcademicQueries.timeout);
});

class BackendMonitorPage extends ConsumerWidget {
  const BackendMonitorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref
        .watch(_monitorProvider)
        .when(
          loading: () => const LoadingView(),
          error: (_, _) => MessageView(
            icon: Icons.error_outline,
            message: l.adminError,
            action: TextButton(
              onPressed: () => ref.invalidate(_monitorProvider),
              child: Text(l.accountRefresh),
            ),
          ),
          data: (rows) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(_monitorProvider);
              await ref.read(_monitorProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                SectionTitle(l.classes),
                if (rows.isEmpty) Text(l.noAcademicRecords),
                for (final row in rows)
                  AppCard(
                    child: ExpansionTile(
                      title: Text(
                        '${row['courses']['name']} · ${row['section']}',
                      ),
                      subtitle: Text(
                        '${row['semesters']['code']} · ${l.seats} '
                        '${(row['class_enrollments'] as List).length + (row['reserved_seats'] as int)}/${row['capacity']}',
                      ),
                      children: [
                        for (final enrollment
                            in row['class_enrollments'] as List)
                          ListTile(
                            title: Text(
                              enrollment['students']['profiles']['full_name']
                                  as String,
                            ),
                            subtitle: Text(
                              enrollment['students']['nim'] as String,
                            ),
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
