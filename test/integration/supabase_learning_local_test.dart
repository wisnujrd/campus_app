import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:campus_app/features/elearning/repositories/supabase_learning_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final env = Platform.environment;
  final enabled = env['KAMPUSONE_TEST_LEARNING_DART'] == '1';
  test(
    'Supabase adapter uploads bytes and exposes published files only',
    skip: !enabled ? 'Requires the Stage 4 local fixture runner' : false,
    () async {
      final origin = Uri.parse(env['KAMPUSONE_TEST_API']!);
      expect(origin.origin, 'http://127.0.0.1:54321');
      final accounts = jsonDecode(env['KAMPUSONE_TEST_ACCOUNTS']!) as List;
      final student = SupabaseClient(
        origin.origin,
        env['KAMPUSONE_TEST_ANON']!,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final teacher = SupabaseClient(
        origin.origin,
        env['KAMPUSONE_TEST_ANON']!,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(student.dispose);
      addTearDown(teacher.dispose);
      await student.auth.signInWithPassword(
        email: accounts[0][0] as String,
        password: accounts[0][1] as String,
      );
      await teacher.auth.signInWithPassword(
        email: accounts[1][0] as String,
        password: accounts[1][1] as String,
      );
      final studentRepo = SupabaseLearningRepository(student, origin);
      final teacherRepo = SupabaseLearningRepository(teacher, origin);
      final classId = env['KAMPUSONE_TEST_CLASS']!;
      expect(
        (await teacherRepo.classes()).any((c) => c['id'] == classId),
        isTrue,
      );
      final bytes = Uint8List.fromList(utf8.encode('Flutter adapter fixture'));
      final file = await teacherRepo.upload(
        classId,
        'material',
        'flutter.txt',
        bytes,
      );
      await expectLater(
        studentRepo.download(file['id'] as String),
        throwsA(isA<FunctionException>()),
      );
      await teacherRepo.save(classId, 'material', null, {
        'title': 'Flutter adapter material',
        'body': 'Persistent fixture',
        'format': 'document',
        'attachment_id': file['id'],
        'publication': 'publish',
      });
      final materials =
          (await studentRepo.detail(classId))['materials'] as List;
      final row =
          materials.singleWhere((m) => m['title'] == 'Flutter adapter material')
              as Map;
      expect(row['completed'], isFalse);
      final download = await http.get(
        await studentRepo.download(file['id'] as String),
      );
      expect(download.statusCode, 200);
      expect(download.bodyBytes, bytes);
      await studentRepo.complete(row['id'] as String);
      final updated = (await studentRepo.detail(classId))['materials'] as List;
      expect(
        updated.singleWhere((m) => m['id'] == row['id'])['completed'],
        isTrue,
      );
    },
  );
}
