import 'package:campus_app/features/academic/providers/academic_providers.dart';
import 'package:campus_app/features/academic/repositories/academic_repository.dart';
import 'package:campus_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:campus_app/features/dashboard/repositories/dashboard_repository.dart';
import 'package:campus_app/features/elearning/providers/learning_providers.dart';
import 'package:campus_app/features/elearning/repositories/learning_repository.dart';
import 'package:campus_app/features/elearning/services/learning_storage.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/features/elearning/pages/elearning_page.dart';
import 'package:campus_app/features/grades/pages/grades_page.dart';
import 'package:campus_app/features/schedule/pages/schedule_page.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget page(Widget child, String profile) {
    final db = MockDatabase();
    return ProviderScope(
      overrides: [
        learningRepositoryProvider.overrideWithValue(
          MockLearningRepository(
            db,
            profile,
            UserRole.student,
            DateTime.now,
            MockLearningStorage(),
          ),
        ),
        academicRepositoryProvider.overrideWithValue(
          MockAcademicRepository(db, profile),
        ),
        dashboardRepositoryProvider.overrideWithValue(
          MockDashboardRepository(db, profile),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets(
    'term selection and trend remain available in the compact grade view',
    (tester) async {
      await tester.pumpWidget(page(const GradesPage(), 'pr-student'));
      await tester.pumpAndSettle();
      expect(find.text('Basis Data Lanjut'), findsOneWidget);
      await tester.tap(find.text('Semester 3'));
      await tester.pumpAndSettle();
      expect(find.text('Basis Data Lanjut'), findsNothing);
      expect(find.text('Mata Kuliah 19'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.insights_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNWidgets(4));
    },
  );

  testWidgets('student opens a material and updates progress', (tester) async {
    await tester.pumpWidget(page(const ElearningPage(), 'pr-st2'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('State Management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as studied'));
    await tester.pumpAndSettle();
    expect(find.text('Studied'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Learning progress · 100%'), findsOneWidget);
  });

  testWidgets(
    'course search uses only enrolled classes and available material',
    (tester) async {
      await tester.pumpWidget(page(const ElearningPage(), 'pr-st2'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pemrograman Mobile'), findsOneWidget);
      expect(find.textContaining('Kecerdasan Buatan'), findsNothing);
      await tester.enterText(find.byType(TextField), ' IF502 ');
      await tester.pump();
      expect(find.text('No matching results.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'flutter');
      await tester.pump();
      expect(find.textContaining('State Management'), findsOneWidget);
      expect(find.textContaining('Pemrograman Mobile'), findsNothing);
    },
  );

  testWidgets('calendar selects Tuesday from active week', (tester) async {
    await tester.pumpWidget(page(const SchedulePage(), 'pr-student'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('15'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Rekayasa Perangkat Lunak'), findsOneWidget);
    expect(find.text('Pemrograman Mobile'), findsNothing);
  });
}
