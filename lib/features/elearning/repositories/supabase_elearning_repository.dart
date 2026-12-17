import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/user_role.dart';
import '../models/learning.dart';
import 'elearning_repository.dart';

/// E-Learning adapter for Supabase. Reads follow RLS; every write goes through
/// validated RPCs, and files use private buckets with server-issued signed URLs.
class SupabaseElearningRepository implements ElearningRepository {
  SupabaseElearningRepository(this._client, this.profile, this.role);
  final SupabaseClient _client;
  final String profile;
  final UserRole role;

  static const _timeout = Duration(seconds: 20);
  static const _functionsTimeout = Duration(seconds: 25);
  static const _classFields =
      'id,section,semester_id,courses(code,name,credits),'
      'class_lecturers(lecturers(profiles!lecturers_id_fkey(full_name)))';
  static const _materialFields =
      'id,class_id,title,description,kind,external_url,published_at,'
      'updated_at,attachment_id,class_meetings(number),'
      'attachment_objects(filename,size_bytes)';
  static const _assignmentFields =
      'id,class_id,title,instructions,max_score,due_at,published_at,'
      'updated_at,attachment_id,class_meetings(number),'
      'attachment_objects(filename,size_bytes)';
  static const _announcementFields =
      'id,class_id,title,body,published_at,updated_at,class_meetings(number)';
  static const _submissionFields =
      'assignment_id,enrollment_id,attachment_id,submitted_at,score,feedback,'
      'attachment_objects(filename,size_bytes)';

  final Map<String, String?> _enrollments = {};

  @override
  bool get teacher => role == UserRole.lecturer;
  @override
  bool get demo => false;
  @override
  DateTime now() => DateTime.now();

  @override
  Future<List<LearningClass>> classes() => _guard(() async {
    if (role != UserRole.student && role != UserRole.lecturer) {
      return const <LearningClass>[];
    }
    final rows = role == UserRole.lecturer
        ? await _client
              .from('class_lecturers')
              .select('class_id')
              .eq('lecturer_id', profile)
              .limit(100)
              .timeout(_timeout)
        : await _client
              .from('class_enrollments')
              .select('class_id')
              .eq('student_id', profile)
              .limit(100)
              .timeout(_timeout);
    final ids = rows.map((row) => row['class_id'] as String).toSet().toList();
    if (ids.isEmpty) return const <LearningClass>[];
    final term = await _client
        .from('semesters')
        .select('id')
        .eq('active', true)
        .maybeSingle()
        .timeout(_timeout);
    var query = _client
        .from('course_classes')
        .select(_classFields)
        .inFilter('id', ids);
    if (term?['id'] case final String termId) {
      query = query.eq('semester_id', termId);
    }
    final classes = await query.order('section').limit(100).timeout(_timeout);
    return [
      for (final row in classes)
        if (learningClassFromRow(row) case final value?) value,
    ];
  });

  @override
  Future<List<LearningItem>> items(String classId) => _guard(() async {
    final results = await Future.wait([
      _client
          .from('learning_materials')
          .select(_materialFields)
          .eq('class_id', classId)
          .order('updated_at', ascending: false)
          .limit(200)
          .timeout(_timeout),
      _client
          .from('assignments')
          .select(_assignmentFields)
          .eq('class_id', classId)
          .order('updated_at', ascending: false)
          .limit(200)
          .timeout(_timeout),
      _client
          .from('class_announcements')
          .select(_announcementFields)
          .eq('class_id', classId)
          .order('updated_at', ascending: false)
          .limit(200)
          .timeout(_timeout),
    ]);
    return [
      for (final row in results[0])
        learningItemFromRow(row, LearningKind.material),
      for (final row in results[1])
        learningItemFromRow(row, LearningKind.assignment),
      for (final row in results[2])
        learningItemFromRow(row, LearningKind.announcement),
    ];
  });

  Future<String?> _enrollmentId(String classId) async {
    if (_enrollments.containsKey(classId)) return _enrollments[classId];
    final row = await _client
        .from('class_enrollments')
        .select('id')
        .eq('class_id', classId)
        .eq('student_id', profile)
        .maybeSingle()
        .timeout(_timeout);
    return _enrollments[classId] = row?['id'] as String?;
  }

  @override
  Future<double> progress(String classId) => _guard(() async {
    if (role != UserRole.student) return 0;
    final items = await this.items(classId);
    final materials = items
        .where((item) => item.kind == LearningKind.material)
        .toList();
    if (materials.isEmpty) return 0;
    final enrollment = await _enrollmentId(classId);
    if (enrollment == null) return 0;
    final rows = await _client
        .from('learning_progress')
        .select('material_id')
        .eq('class_id', classId)
        .eq('enrollment_id', enrollment)
        .limit(500)
        .timeout(_timeout);
    final done = rows.map((row) => row['material_id'] as String).toSet();
    final count = materials.where((item) => done.contains(item.id)).length;
    return (count / materials.length).clamp(0.0, 1.0).toDouble();
  });

  @override
  Future<bool> studied(LearningItem item) => _guard(() async {
    if (role != UserRole.student) return false;
    final enrollment = await _enrollmentId(item.classId);
    if (enrollment == null) return false;
    final row = await _client
        .from('learning_progress')
        .select('material_id')
        .eq('material_id', item.id)
        .eq('enrollment_id', enrollment)
        .maybeSingle()
        .timeout(_timeout);
    return row != null;
  });

  @override
  Future<void> mark(LearningItem item) => _guard(() async {
    await _client
        .rpc<void>('mark_learning_material', params: {'material': item.id})
        .timeout(_timeout);
  });

  @override
  Future<LearningItem> save(LearningItem item, {LearningUpload? upload}) =>
      _guard(() async {
        String? attachmentId = item.attachmentId;
        if (upload != null) {
          final bucket = switch (item.kind) {
            LearningKind.material => 'campus-materials',
            LearningKind.assignment => 'campus-assignments',
            LearningKind.announcement => throw LearningIssue.invalid,
          };
          attachmentId = await _upload(upload, bucket, item.classId);
        }
        final assignment = item.kind == LearningKind.assignment;
        final material = item.kind == LearningKind.material;
        final saved = await _client
            .rpc<String>(
              'save_learning_item',
              params: {
                'target_id': item.id.isEmpty ? null : item.id,
                'target_class': item.classId,
                'item_kind': item.kind.name,
                'meeting_number': item.meeting,
                'item_title': item.title,
                'item_body': item.body,
                'material_format': material ? item.format.name : null,
                'external_url': item.url?.toString(),
                'is_published': item.published,
                'deadline': assignment
                    ? item.deadline?.toUtc().toIso8601String()
                    : null,
                'maximum': assignment && item.maximum.isFinite
                    ? item.maximum
                    : null,
                'attachment': attachmentId,
              },
            )
            .timeout(_timeout);
        final refreshed = await items(item.classId);
        return refreshed.where((row) => row.id == saved).firstOrNull ??
            (throw LearningIssue.invalid);
      });

  @override
  Future<void> remove(LearningItem item) => _guard(() async {
    await _client
        .rpc<void>(
          'delete_learning_item',
          params: {'target_id': item.id, 'item_kind': item.kind.name},
        )
        .timeout(_timeout);
  });

  @override
  Future<Submission?> submission(LearningItem item) => _guard(() async {
    if (role != UserRole.student) throw LearningIssue.forbidden;
    final enrollment = await _enrollmentId(item.classId);
    if (enrollment == null) return null;
    final row = await _client
        .from('assignment_submissions')
        .select(_submissionFields)
        .eq('assignment_id', item.id)
        .eq('enrollment_id', enrollment)
        .maybeSingle()
        .timeout(_timeout);
    if (row == null) return null;
    return submissionFromRow(row);
  });

  @override
  Future<void> submit(LearningItem item, LearningUpload upload) =>
      _guard(() async {
        if (role != UserRole.student) throw LearningIssue.forbidden;
        final attachment = await _upload(
          upload,
          'campus-submissions',
          item.classId,
        );
        await _client
            .rpc<void>(
              'submit_learning_assignment',
              params: {'assignment': item.id, 'attachment': attachment},
            )
            .timeout(_timeout);
      });

  @override
  Future<List<SubmissionRow>> roster(LearningItem item) => _guard(() async {
    if (role != UserRole.lecturer) throw LearningIssue.forbidden;
    final assignment = await _client
        .from('class_lecturers')
        .select('class_id')
        .eq('class_id', item.classId)
        .eq('lecturer_id', profile)
        .maybeSingle()
        .timeout(_timeout);
    if (assignment == null) throw LearningIssue.forbidden;
    final results = await Future.wait([
      _client
          .from('class_enrollments')
          .select('id,students(profiles!students_id_fkey(full_name))')
          .eq('class_id', item.classId)
          .limit(500)
          .timeout(_timeout),
      _client
          .from('assignment_submissions')
          .select(_submissionFields)
          .eq('assignment_id', item.id)
          .limit(500)
          .timeout(_timeout),
    ]);
    final submissions = {
      for (final row in results[1])
        row['enrollment_id'] as String: submissionFromRow(row),
    };
    final rows = <SubmissionRow>[];
    for (final row in results[0]) {
      final student = row['students'];
      final profiles = student is Map ? student['profiles'] : null;
      final name = profiles is Map && profiles['full_name'] is String
          ? profiles['full_name'] as String
          : '';
      final id = row['id'] as String;
      rows.add((id: id, name: name, submission: submissions[id]));
    }
    rows.sort((a, b) => a.name.compareTo(b.name));
    return rows;
  });

  @override
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  ) => _guard(() async {
    await _client
        .rpc<void>(
          'grade_learning_submission',
          params: {
            'assignment': item.id,
            'target_enrollment': enrollment,
            'score_value': value,
            'grade_feedback': feedback,
          },
        )
        .timeout(_timeout);
  });

  @override
  Future<String?> fileUrl(String attachmentId) => _guard(() async {
    final data = await _invoke({
      'operation': 'sign_download',
      'attachment_id': attachmentId,
    });
    final url = data['url'];
    if (url is! String || url.isEmpty) throw LearningIssue.invalid;
    return _publicUrl(url);
  });

  /// The local Edge runtime signs objects against its internal `kong` host.
  /// Replace that host with the public Supabase origin the app is using.
  String _publicUrl(String value) {
    final signed = Uri.tryParse(value);
    final base = Uri.tryParse(_client.rest.url);
    if (signed == null || base == null || signed.host == base.host) {
      return value;
    }
    return base
        .replace(
          path: signed.path,
          query: signed.hasQuery ? signed.query : null,
          fragment: signed.hasFragment ? signed.fragment : null,
        )
        .toString();
  }

  Future<String> _upload(
    LearningUpload upload,
    String bucket,
    String? classId,
  ) async {
    final mediaType = upload.mediaType ?? _mediaType(upload.name);
    final bytes = upload.bytes;
    final prepared = await _invoke({
      'operation': 'prepare_upload',
      'bucket': bucket,
      'filename': upload.name,
      'media_type': mediaType,
      'size': bytes.length,
      if (classId != null) 'class_id': classId,
    });
    final bucketName = prepared['bucket'];
    final path = prepared['path'];
    final token = prepared['token'];
    if (bucketName is! String || path is! String || token is! String) {
      throw LearningIssue.invalid;
    }
    await _client.storage
        .from(bucketName)
        .uploadBinaryToSignedUrl(
          path,
          token,
          bytes,
          FileOptions(contentType: mediaType, cacheControl: '60'),
        )
        .timeout(_timeout);
    return await _client
        .rpc<String>(
          'register_my_attachment',
          params: {
            'target_bucket': bucketName,
            'target_path': path,
            'target_filename': upload.name,
            'target_media_type': mediaType,
            'target_size': bytes.length,
          },
        )
        .timeout(_timeout);
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    final response = await _client.functions
        .invoke('campus-files', body: body)
        .timeout(_functionsTimeout);
    dynamic data = response.data;
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        throw LearningIssue.invalid;
      }
    }
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw LearningIssue.invalid;
    }
    return Map<String, dynamic>.from(data);
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (error) {
      if (learningIssueOf(error) case final issue?) throw issue;
      rethrow;
    } on FunctionException catch (error) {
      if (error.status == 403) throw LearningIssue.forbidden;
      throw LearningIssue.invalid;
    } on StorageException catch (error) {
      if (error.statusCode == '403') throw LearningIssue.forbidden;
      throw LearningIssue.invalid;
    }
  }
}

LearningIssue? learningIssueOf(PostgrestException error) {
  final message = error.message.toLowerCase();
  if (message.contains('learning_deadline') ||
      message.contains('assignment_closed')) {
    return LearningIssue.deadline;
  }
  if (message.contains('learning_graded') ||
      message.contains('submission_graded')) {
    return LearningIssue.graded;
  }
  return switch (error.code) {
    '42501' => LearningIssue.forbidden,
    '22023' || '23514' || '23503' || '23505' => LearningIssue.invalid,
    _ => null,
  };
}

String _mediaType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.txt')) return 'text/plain';
  if (lower.endsWith('.doc')) return 'application/msword';
  if (lower.endsWith('.docx')) {
    return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  }
  return 'application/octet-stream';
}

Map<String, dynamic>? _map(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  if (value is List && value.isNotEmpty && value.first is Map) {
    return Map<String, dynamic>.from(value.first as Map);
  }
  return null;
}

LearningFile? _fileFrom(Object? value) {
  final map = _map(value);
  if (map == null) return null;
  final name = map['filename'];
  final size = map['size_bytes'];
  if (name is! String || size is! num) return null;
  return (name: name, size: size.toInt());
}

DateTime _localTime(Object? value) {
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed.toLocal();
  }
  return DateTime.now();
}

LearningClass? learningClassFromRow(Map<String, dynamic> row) {
  final course = row['courses'];
  if (course is! Map) return null;
  final code = course['code'];
  final name = course['name'];
  final credits = course['credits'];
  final id = row['id'];
  final section = row['section'];
  if (id is! String ||
      code is! String ||
      name is! String ||
      credits is! num ||
      section is! String) {
    return null;
  }
  final lecturers = (row['class_lecturers'] as List<dynamic>?) ?? const [];
  final lecturer = lecturers
      .map((row) {
        if (row is! Map) return null;
        final lecturer = row['lecturers'];
        if (lecturer is! Map) return null;
        final profile = lecturer['profiles'];
        return profile is Map ? profile['full_name'] as String? : null;
      })
      .whereType<String>()
      .join(', ');
  return (
    id: id,
    title: name,
    code: code,
    lecturer: lecturer,
    credits: credits.toInt(),
    section: section,
  );
}

LearningItem learningItemFromRow(Map<String, dynamic> row, LearningKind kind) {
  final meeting = _map(row['class_meetings']);
  final format =
      MaterialKind.values.asNameMap()[row['kind']] ?? MaterialKind.text;
  final rawUrl = row['external_url'];
  final parsedUrl = rawUrl is String ? Uri.tryParse(rawUrl) : null;
  final url =
      parsedUrl != null &&
          (parsedUrl.scheme == 'http' || parsedUrl.scheme == 'https') &&
          parsedUrl.host.isNotEmpty
      ? parsedUrl
      : null;
  final deadline = kind == LearningKind.assignment && row['due_at'] is String
      ? DateTime.tryParse(row['due_at'] as String)?.toLocal()
      : null;
  final maximum = row['max_score'];
  return LearningItem(
    id: row['id'] as String,
    classId: row['class_id'] as String,
    kind: kind,
    meeting: (meeting?['number'] as num?)?.toInt() ?? 1,
    title: row['title'] as String,
    body: switch (kind) {
      LearningKind.material => row['description'] as String? ?? '',
      LearningKind.assignment => row['instructions'] as String? ?? '',
      LearningKind.announcement => row['body'] as String? ?? '',
    },
    updated: _localTime(
      row['updated_at'] ?? row['published_at'] ?? row['due_at'],
    ),
    published: row['published_at'] != null,
    format: kind == LearningKind.material ? format : MaterialKind.text,
    attachment: _fileFrom(row['attachment_objects']),
    attachmentId: row['attachment_id'] as String?,
    url: url,
    deadline: deadline,
    maximum: maximum is num ? maximum.toDouble() : 100,
  );
}

Submission submissionFromRow(Map<String, dynamic> row) {
  final file = _fileFrom(row['attachment_objects']) ?? (name: '', size: 0);
  final score = row['score'];
  return Submission(
    row['assignment_id'] as String,
    row['enrollment_id'] as String,
    file,
    _localTime(row['submitted_at']),
    score: score is num ? score.toDouble() : null,
    feedback: row['feedback'] as String?,
    attachmentId: row['attachment_id'] as String?,
  );
}
