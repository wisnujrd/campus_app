import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/core/router/nav_items.dart';
import 'package:campus_app/core/theme/app_theme.dart';
import 'package:campus_app/features/academic/providers/academic_providers.dart';
import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/attendance/providers/attendance_providers.dart';
import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/classes/providers/lecturer_providers.dart';
import 'package:campus_app/features/classes/repositories/lecturer_repository.dart';
import 'package:campus_app/features/elearning/providers/learning_providers.dart';
import 'package:campus_app/features/elearning/repositories/learning_repository.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/features/notifications/providers/campus_services.dart';
import 'package:campus_app/features/finance/providers/payment_providers.dart';
import 'package:campus_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:campus_app/shared/providers/mock_database_provider.dart';
import 'package:campus_app/shared/widgets/app_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('phone login shows email and password and switches language', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, child) => MaterialApp.router(
            routerConfig: ref.watch(routerProvider),
            locale: ref.watch(localeProvider),
            theme: AppTheme.build(
              Brightness.light,
              textTheme: ThemeData.light().textTheme,
            ),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('ID / EN'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        AppLocalizations.of(tester.element(find.byType(FilledButton))).login,
      ),
      findsOneWidget,
    );
    expect(find.text('Masuk'), findsNothing);
  });

  for (final role in UserRole.values) {
    testWidgets('responsive navigation for ${role.name}', (tester) async {
      final db = MockDatabase();
      final container = ProviderContainer(
        overrides: [
          mockDatabaseProvider.overrideWithValue(db),
          attendanceDemoProvider.overrideWithValue(true),
          paymentDemoProvider.overrideWithValue(true),
          campusServicesDemo.overrideWithValue(true),
          learningRepositoryProvider.overrideWith(
            (ref) => MockLearningRepository(
              db,
              ref.watch(currentProfileProvider)?.id ?? '',
              role,
              DateTime.now,
              MockLearningStorage(),
            ),
          ),
          authRepositoryProvider.overrideWithValue(MockAuthRepository(db)),
          academicRepositoryProvider.overrideWithValue(
            MockAcademicRepository(db, 'pr-student'),
          ),
          dashboardRepositoryProvider.overrideWithValue(
            MockDashboardRepository(db, 'pr-student'),
          ),
          lecturerRepositoryProvider.overrideWithValue(
            MockLecturerRepository(db, 'pr-lecturer'),
          ),
        ],
      );
      addTearDown(container.dispose);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await container
          .read(sessionProvider.notifier)
          .signIn(MockDatabase.accounts[role]!, MockDatabase.demoPassword);
      final router = container.read(routerProvider);
      for (final width in [360, 390, 768, 1280, 1440]) {
        tester.view.physicalSize = Size(width.toDouble(), 850);
        final dark = width == 390 || width == 1280;
        final brightness = dark ? Brightness.dark : Brightness.light;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.build(
                brightness,
                textTheme: ThemeData(brightness: brightness).textTheme,
              ),
              locale: Locale(dark ? 'en' : 'id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final path in sidebarPaths(role)) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$role $width $path');
          expect(router.routerDelegate.currentConfiguration.uri.path, path);
          expect(
            find.byType(NavigationBar),
            width < 600 ? findsOneWidget : findsNothing,
            reason: '$role $width $path',
          );
          if (role != UserRole.admin || path != '/dashboard') {
            expect(find.byType(ComingSoonView), findsNothing);
          }
        }
      }
    });
  }
}
