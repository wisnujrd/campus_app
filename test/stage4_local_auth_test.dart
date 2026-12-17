import 'dart:convert';
import 'dart:io';

import 'package:campus_app/core/config/app_config.dart';
import 'package:campus_app/core/router/app_router.dart';
import 'package:campus_app/features/academic/repositories/supabase_academic_repository.dart';
import 'package:campus_app/features/admin/repositories/supabase_academic_admin_repository.dart';
import 'package:campus_app/features/classes/repositories/supabase_lecturer_repository.dart';
import 'package:campus_app/shared/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('browser configuration accepts public keys only', () {
    String jwt(String role) =>
        'header.${base64Url.encode(utf8.encode(jsonEncode({'role': role})))}.sig';
    expect(AppConfig.isPublicKey(jwt('anon')), isTrue);
    expect(AppConfig.isPublicKey(jwt('service_role')), isFalse);
    expect(AppConfig.isPublicKey('sb_secret_invalid'), isFalse);
    expect(AppConfig.isPublicKey('sb_publishable_example'), isTrue);
    expect(AppConfig.isPublicKey('header.!.signature'), isFalse);
  });

  test('backend mode limits where and in which build the app connects', () {
    const key = 'sb_publishable_example';
    const hosted = 'https://abcdefghijklmnopqrst.supabase.co';
    bool allows(
      String mode,
      String url, {
      bool release = false,
      String k = key,
    }) =>
        AppConfig.allowsBackend(mode: mode, url: url, key: k, release: release);

    expect(allows('local', 'http://127.0.0.1:54321'), isTrue);
    expect(allows('local', 'http://127.0.0.1:54321', release: true), isFalse);
    expect(allows('local', hosted), isFalse);
    expect(allows('remote', hosted), isTrue);
    expect(allows('remote', hosted, release: true), isTrue);
    expect(
      allows('remote', 'http://abcdefghijklmnopqrst.supabase.co'),
      isFalse,
    );
    expect(
      allows('remote', 'https://abcdefghijklmnopqrst.supabase.co:8443'),
      isFalse,
    );
    expect(allows('remote', 'https://evil.example.com'), isFalse);
    expect(allows('remote', 'https://x.supabase.co.evil.com'), isFalse);
    expect(allows('remote', 'http://127.0.0.1:54321'), isFalse);
    expect(allows('remote', hosted, k: 'sb_secret_invalid'), isFalse);
    expect(allows('remote', '$hosted?x=1'), isFalse);
    expect(allows('production', hosted), isFalse);
  });

  final env = Platform.environment;
  test(
    'real local Supabase login, session restoration, isolation and routing',
    () async {
      final client = SupabaseClient(
        env['KAMPUSONE_TEST_API']!,
        env['KAMPUSONE_TEST_ANON']!,
      );
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(client)],
      );
      addTearDown(() async {
        container.dispose();
        await client.dispose();
      });
      final accounts =
          jsonDecode(env['KAMPUSONE_TEST_ACCOUNTS']!) as List<dynamic>;
      final iterator = container.read(sessionProvider.notifier);
      final profiles = <String>{};
      for (final [email as String, password as String, role as String]
          in accounts) {
        await iterator.signIn(email, password);
        final identity = container.read(currentProfileProvider)!;
        expect(identity.email, email);
        expect(profiles.add(identity.id), isTrue);
        final actualRole = container.read(sessionProvider)!;
        expect(actualRole.name, role);
        expect(
          guard(actualRole, '/admin/users'),
          role == 'admin' ? isNull : '/unauthorized',
        );
        final classId = env['KAMPUSONE_TEST_CLASS'];
        if (classId != null && classId.isNotEmpty) {
          if (role == 'student') {
            final data = await SupabaseAcademicRepository(
              client,
              identity.id,
            ).load();
            expect(
              data.enrolled.singleWhere((row) => row.classId == classId).day,
              5,
            );
            expect(data.grades.single.point, 4);
            expect(data.grades.single.passed, isTrue);
            expect(data.planStatus, 'approved');
          } else if (role == 'lecturer') {
            final data = await SupabaseLecturerRepository(
              client,
              iterator.identity,
            ).load();
            final fixture = data.classes.singleWhere(
              (row) => row.info.classId == classId,
            );
            expect(fixture.students.length, 1);
            expect(fixture.schedules.single.day, 5);
            expect(fixture.published, isTrue);
          } else {
            final admin = SupabaseAcademicAdminRepository(client);
            expect((await admin.dashboard())['classes'], greaterThan(0));
            expect(
              (await admin.plans()).any((row) => row['status'] == 'approved'),
              isTrue,
            );
          }
        }
        final restored = ProviderContainer(
          overrides: [supabaseClientProvider.overrideWithValue(client)],
        );
        try {
          restored.read(sessionProvider);
          final deadline = DateTime.now().add(const Duration(seconds: 10));
          while (restored.read(currentProfileProvider) == null &&
              DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          expect(restored.read(currentProfileProvider)?.id, identity.id);
        } finally {
          restored.dispose();
        }
        iterator.signOut();
        expect(container.read(currentProfileProvider), isNull);
        expect(guard(container.read(sessionProvider), '/profile'), '/login');
        final deadline = DateTime.now().add(const Duration(seconds: 10));
        while (client.auth.currentSession != null &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(client.auth.currentSession, isNull);
      }
    },
    skip: env['KAMPUSONE_TEST_ACCOUNTS'] == null
        ? 'Requires the isolated native account runner'
        : false,
  );
}
