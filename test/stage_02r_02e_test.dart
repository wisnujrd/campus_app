import 'package:campus_app/features/classes/providers/lecturer_providers.dart';
import 'package:campus_app/features/classes/repositories/lecturer_repository.dart';
import 'package:campus_app/features/profile/providers/academic_profile_provider.dart';
import 'package:campus_app/features/schedule/pages/schedule_page.dart';
import 'package:campus_app/features/settings/pages/settings_page.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _LecturerSession extends SessionNotifier {
  @override
  UserRole? build() => UserRole.lecturer;
}

void main() {
  testWidgets('settings switches application theme and language', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, child) {
            return MaterialApp(
              locale: ref.watch(localeProvider),
              theme: ThemeData.light(),
              darkTheme: ThemeData.dark(),
              themeMode: ref.watch(themeModeProvider),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const Scaffold(body: SettingsPage()),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final page = find.byType(SettingsPage);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(page)).brightness, Brightness.dark);
  });

  test('academic profile stays scoped by profile and role', () {
    final db = MockDatabase();
    final first = academicProfile(db, 'pr-student', UserRole.student)!;
    final peer = academicProfile(db, 'pr-st2', UserRole.student)!;
    expect(first.identifier, isNot(peer.identifier));
    expect(first.semester, 5);
    expect(peer.semester, 1);
    expect(academicProfile(db, 'pr-lecturer', UserRole.student), isNull);
    final firstTeacher = academicProfile(db, 'pr-lecturer', UserRole.lecturer)!;
    final secondTeacher = academicProfile(
      db,
      'pr-lecturer2',
      UserRole.lecturer,
    )!;
    expect(firstTeacher.classes.single, contains('Pemrograman Mobile'));
    expect(secondTeacher.classes.single, contains('Kecerdasan Buatan'));
    expect(firstTeacher.identifier, isNot(secondTeacher.identifier));
  });

  testWidgets(
    'lecturer calendar filters assigned classes and ends at exact boundary',
    (tester) async {
      final db = MockDatabase(now: DateTime(2026, 12, 14, 10, 30));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_LecturerSession.new),
            lecturerRepositoryProvider.overrideWithValue(
              MockLecturerRepository(db, 'pr-lecturer'),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: SchedulePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pemrograman Mobile'), findsOneWidget);
      expect(find.text('Kecerdasan Buatan'), findsNothing);
      final l = AppLocalizations.of(tester.element(find.byType(SchedulePage)));
      expect(find.text(l.done), findsOneWidget);
      expect(find.text(l.ongoing), findsNothing);
    },
  );
}
