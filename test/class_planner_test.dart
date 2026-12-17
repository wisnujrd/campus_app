import 'package:campus_app/features/admin/pages/class_planner_page.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'class planner validates inputs and preserves the draft on back',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ClassPlannerPage(
            options: const {
              'semester_id': [
                {'id': 'term', 'code': '2027-1'},
              ],
              'course_id': [
                {'id': 'course', 'name': 'Programming'},
              ],
              'room_id': [
                {'id': 'room', 'name': 'Room 101'},
              ],
            },
            save: (_, _) async => throw StateError('Save should not run'),
          ),
        ),
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsWidgets);

      final dropdowns = find.byType(DropdownButtonFormField<String>);
      for (final (index, label) in [
        (0, '2027-1'),
        (1, 'Programming'),
        (2, 'Room 101'),
      ]) {
        await tester.ensureVisible(dropdowns.at(index));
        await tester.tap(dropdowns.at(index));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }
      final section = find.byKey(const ValueKey('section'));
      await tester.ensureVisible(section);
      await tester.enterText(section, 'AB');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('2/4  Schedule'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Back'));
      await tester.pumpAndSettle();
      expect(find.text('AB'), findsOneWidget);
      expect(find.text('Programming'), findsOneWidget);
    },
  );
}
