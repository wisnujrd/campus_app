import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../academic/models/academic_models.dart';
import '../../academic/providers/academic_providers.dart';
import '../../admin/repositories/supabase_academic_admin_repository.dart';
import '../../classes/providers/lecturer_providers.dart';

class BackendAcademicDashboard extends ConsumerWidget {
  const BackendAcademicDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(sessionProvider);
    final name = ref.watch(currentProfileProvider)?.fullName ?? '';
    Widget stat(String label, Object value) => AppCard(
      child: ListTile(title: Text(label), trailing: Text('$value')),
    );
    Widget link(String label, String path) =>
        TextButton(onPressed: () => context.go(path), child: Text(label));
    Widget page(List<Widget> items) => ListView(
      padding: const EdgeInsets.all(20),
      children: [
        BlueBanner(name.isEmpty ? l.appName : name),
        const SizedBox(height: 16),
        ...items,
      ],
    );
    Widget content<T>(
      AsyncValue<T> value,
      VoidCallback reload,
      List<Widget> Function(T) buildItems,
    ) => value.when(
      loading: () => const LoadingView(),
      error: (_, __) => MessageView(
        icon: Icons.error_outline,
        message: l.adminError,
        action: TextButton(onPressed: reload, child: Text(l.accountRefresh)),
      ),
      data: (data) => page([
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            onPressed: reload,
            tooltip: l.accountRefresh,
            icon: const Icon(Icons.refresh),
          ),
        ),
        ...buildItems(data),
      ]),
    );
    return switch (role) {
      UserRole.admin => content(
        ref.watch(academicAdminOverviewProvider),
        () => ref.invalidate(academicAdminOverviewProvider),
        (data) => [
          stat(l.student, data['students']!),
          stat(l.lecturer, data['lecturers']!),
          stat(l.classes, data['classes']!),
          stat(l.submitted, data['plans']!),
          Wrap(
            children: [
              link(l.adminUsers, '/admin/users'),
              link(l.adminMaster, '/admin/master'),
              link(l.studyPlan, '/admin/plans'),
            ],
          ),
        ],
      ),
      UserRole.lecturer => content(
        ref.watch(lecturerProvider),
        () => ref.invalidate(lecturerProvider),
        (data) => [
          stat(l.classes, data.activeClasses.length),
          stat(l.studentList, data.studentCount),
          for (final cls in data.activeClasses)
            stat(cls.info.name, cls.students.length),
          Wrap(
            children: [
              link(l.schedule, '/schedule'),
              link(l.classes, '/classes'),
            ],
          ),
        ],
      ),
      UserRole.student => content(
        ref.watch(academicProvider),
        () => ref.invalidate(academicProvider),
        (data) => [
          stat(l.profileTerm, data.planSemesterId),
          stat('IPK', gpaOf(data.grades).toStringAsFixed(2)),
          stat(
            l.classes,
            data.enrolled.map((cls) => cls.classId).toSet().length,
          ),
          for (final cls in data.enrolled)
            stat(cls.name, '${cls.start} – ${cls.end}'),
          Wrap(
            children: [
              link(l.schedule, '/schedule'),
              link(l.grades, '/grades'),
              link(l.studyPlan, '/study-plan'),
            ],
          ),
        ],
      ),
      _ => const LoadingView(),
    };
  }
}
