import 'package:campus_app/features/academic/repositories/supabase_academic_repository.dart';
import 'package:campus_app/features/elearning/pages/backend_learning_page.dart';
import 'package:campus_app/features/elearning/repositories/supabase_learning_repository.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StudentSession extends SessionNotifier {
  @override
  UserRole? build() => UserRole.student;
}

class _LearningFixture implements BackendLearningRepository {
  bool completed = false;
  int writes = 0;

  @override
  Future<List<AcademicRow>> classes() async => [
    {
      'id': 'c',
      'code': 'IF501',
      'title': 'Mobile Programming',
      'section': 'A',
      'materials': 1,
      'assignments': 0,
      'completed': completed ? 1 : 0,
    },
  ];

  @override
  Future<AcademicRow> detail(String classId) async => {
    'meetings': [],
    'materials': [
      {
        'id': 'm',
        'title': 'Flutter layouts',
        'description': 'Read the notes',
        'completed': completed,
        'published_at': '2026-12-17T08:00:00Z',
      },
    ],
    'assignments': [],
    'announcements': [],
    'roster': [],
  };

  @override
  Future<void> complete(String id) async {
    expect(id, 'm');
    writes++;
    completed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('student navigates a class and completion is explicit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _LearningFixture();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_StudentSession.new),
          backendLearningRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: BackendLearningPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('IF501 · Mobile Programming A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flutter layouts'));
    await tester.pumpAndSettle();
    expect(find.text('Read the notes'), findsOneWidget);
    expect(repo.writes, 0);
    await tester.ensureVisible(find.text('Mark as studied'));
    await tester.tap(find.text('Mark as studied'));
    await tester.pumpAndSettle();
    expect(repo.writes, 1);
    expect(find.text('Studied'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
