import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../shared/providers/app_providers.dart';
import '../../academic/repositories/supabase_academic_repository.dart';

abstract interface class BackendLearningRepository {
  Future<List<AcademicRow>> classes();
  Future<AcademicRow> detail(String classId);
  Future<void> save(
    String classId,
    String category,
    String? id,
    AcademicRow fields,
  );
  Future<void> complete(String id);
  Future<void> submit(String id, String attachment);
  Future<void> grade(
    String id,
    String enrollment,
    double points,
    String comments,
  );
  Future<AcademicRow> upload(
    String classId,
    String purpose,
    String name,
    Uint8List bytes, {
    String? assignment,
  });
  Future<Uri> download(String file);
}

class SupabaseLearningRepository implements BackendLearningRepository {
  SupabaseLearningRepository(this.client, this.origin);
  final SupabaseClient client;
  final Uri origin;
  static const timeout = SupabaseAcademicQueries.timeout;

  Future<T> _rpc<T>(String name, [AcademicRow? params]) =>
      client.rpc<T>(name, params: params).timeout(timeout);

  @override
  Future<List<AcademicRow>> classes() async =>
      (await _rpc<List<dynamic>>('learning_class_list')).cast<AcademicRow>();

  @override
  Future<AcademicRow> detail(String classId) =>
      _rpc('learning_class_detail', {'target': classId});

  @override
  Future<void> save(
    String classId,
    String category,
    String? id,
    AcademicRow fields,
  ) async {
    await _rpc<String>('write_learning_item', {
      'target': classId,
      'category': category,
      'item': id,
      'fields': fields,
    });
  }

  @override
  Future<void> complete(String id) =>
      _rpc<void>('complete_learning_material', {'target': id});

  @override
  Future<void> submit(String id, String attachment) => _rpc<void>(
    'submit_learning_assignment',
    {'target': id, 'attachment': attachment},
  );

  @override
  Future<void> grade(
    String id,
    String enrollment,
    double points,
    String comments,
  ) => _rpc<void>('grade_learning_assignment', {
    'target': id,
    'enrollment': enrollment,
    'points': points,
    'comments': comments,
  });

  @override
  Future<AcademicRow> upload(
    String classId,
    String purpose,
    String name,
    Uint8List bytes, {
    String? assignment,
  }) async {
    final response = await client.functions
        .invoke(
          'campus-learning-files',
          queryParameters: {
            'op': 'upload',
            'target': classId,
            'purpose': purpose,
            'name': name,
            if (assignment != null) 'assignment': assignment,
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 60));
    return response.data as AcademicRow;
  }

  @override
  Future<Uri> download(String file) async {
    final response = await client.functions
        .invoke(
          'campus-learning-files',
          queryParameters: {'op': 'download', 'id': file},
        )
        .timeout(timeout);
    final data = response.data as AcademicRow;
    final path = Uri.parse(data['path'] as String);
    if (path.hasAuthority ||
        path.hasScheme ||
        !path.path.startsWith('/storage/v1/object/sign/')) {
      throw const FormatException('Invalid signed path');
    }
    return origin
        .resolveUri(path)
        .replace(
          queryParameters: {
            ...path.queryParameters,
            'download': data['name'] as String,
          },
        );
  }
}

final backendLearningRepositoryProvider = Provider<BackendLearningRepository>((
  ref,
) {
  ref.watch(currentProfileProvider);
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Supabase is unavailable');
  return SupabaseLearningRepository(client, Uri.parse(AppConfig.supabaseUrl));
});
final backendLearningClassesProvider =
    FutureProvider.autoDispose<List<AcademicRow>>(
      (ref) => ref.watch(backendLearningRepositoryProvider).classes(),
    );
final backendLearningDetailProvider = FutureProvider.autoDispose
    .family<AcademicRow, String>(
      (ref, id) => ref.watch(backendLearningRepositoryProvider).detail(id),
    );
