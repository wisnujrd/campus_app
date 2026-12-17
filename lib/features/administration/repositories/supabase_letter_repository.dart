import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/user_role.dart';
import '../../elearning/models/learning.dart';
import '../models/letter.dart';
import 'letter_repository.dart';

/// Letter requests from public.letter_requests and their history.
///
/// RLS shows a student their own requests and an admin all of them. Writes
/// go through save_letter and transition_letter, which check the owner, the
/// role and the allowed status change on the server and emit the notices.
class SupabaseLetterRepository implements LetterRepository {
  SupabaseLetterRepository(this._client, this.profile, this.role);
  final SupabaseClient _client;
  final String profile;
  final UserRole role;

  /// The history shows the newest requests only.
  static const limit = 200;
  static const _timeout = Duration(seconds: 20);
  static const _columns =
      'id,student_id,type_code,purpose,extra,status,identity_snapshot,'
      'attachment_id,created_at,updated_at,'
      'attachment_objects!letter_requests_attachment_id_fkey(filename,size_bytes),'
      'issued_letters(serial_number,attachment_id,attachment_objects!issued_letters_attachment_id_fkey(filename,size_bytes)),'
      'letter_status_history(status,note,changed_at)';

  @override
  bool get attachments => role == UserRole.student;

  @override
  Future<String> studentNumber() => _guard(() async {
    final row = await _client
        .from('students')
        .select('nim')
        .eq('id', profile)
        .maybeSingle()
        .timeout(_timeout);
    if (row == null) throw LetterIssue.access;
    return row['nim'] as String;
  });

  @override
  Future<List<LetterRequest>> list() => _guard(() async {
    if (role == UserRole.lecturer) return const [];
    var query = _client.from('letter_requests').select(_columns);
    if (role == UserRole.student) query = query.eq('student_id', profile);
    final rows = await query.order('created_at').limit(limit).timeout(_timeout);
    return [
      for (final row in rows)
        if (letterFromRow(row) case final request?) request,
    ];
  });

  Future<LetterRequest> _fetch(String id) async {
    final row = await _client
        .from('letter_requests')
        .select(_columns)
        .eq('id', id)
        .maybeSingle()
        .timeout(_timeout);
    return (row == null ? null : letterFromRow(row)) ??
        (throw LetterIssue.access);
  }

  @override
  Future<LetterRequest> save(
    LetterType type,
    String purpose,
    String extra,
    ({String name, int size})? file, {
    String? id,
    bool submit = false,
    LearningAttachment? upload,
  }) => _guard(() async {
    if (role != UserRole.student) throw LetterIssue.access;
    if (file != null || !validLetterText(purpose) || !validLetterText(extra)) {
      throw LetterIssue.invalid;
    }
    final attachment = upload == null
        ? null
        : await _upload(upload, 'campus-letter-input');
    final saved = await _client
        .rpc<String>(
          'save_letter',
          params: {
            'request': id,
            'letter_type': type.name,
            'letter_purpose': purpose.trim(),
            'letter_extra': extra.trim(),
            'submit': submit,
            'attachment': attachment,
          },
        )
        .timeout(_timeout);
    return _fetch(saved);
  });

  @override
  Future<void> transition(
    String id,
    LetterStatus target, {
    String note = '',
    LearningAttachment? upload,
  }) => _guard(() async {
    if ((target == LetterStatus.rejected || target == LetterStatus.revision) &&
        note.trim().isEmpty) {
      throw LetterIssue.invalid;
    }
    if (target == LetterStatus.issued && upload != null) {
      final attachment = await _upload(upload, 'campus-issued');
      await _client
          .rpc<void>(
            'issue_letter_with_attachment',
            params: {'request': id, 'attachment': attachment},
          )
          .timeout(_timeout);
    } else {
      await _client
          .rpc<void>(
            'transition_letter',
            params: {'request': id, 'target': target.name, 'note': note.trim()},
          )
          .timeout(_timeout);
    }
  });

  @override
  Future<String> document(String id) => _guard(() async {
    final row = await _client
        .from('issued_letters')
        .select('serial_number')
        .eq('request_id', id)
        .maybeSingle()
        .timeout(_timeout);
    if (row == null) throw LetterIssue.transition;
    return row['serial_number'] as String;
  });

  @override
  Future<String?> fileUrl(String attachmentId) => _guard(() async {
    final response = await _client.functions
        .invoke(
          'campus-files',
          body: {'operation': 'sign_download', 'attachment_id': attachmentId},
        )
        .timeout(_timeout);
    final data = response.data;
    final map = data is Map ? data : null;
    final url = map?['url'];
    if (url is! String || url.isEmpty) throw LetterIssue.invalid;
    return url;
  });

  Future<String> _upload(LearningAttachment upload, String bucket) async {
    final bytes = await upload.read?.call();
    if (bytes == null || bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw LetterIssue.invalid;
    }
    final mediaType = upload.type ?? _mediaType(upload.name);
    final response = await _client.functions
        .invoke(
          'campus-files',
          body: {
            'operation': 'prepare_upload',
            'bucket': bucket,
            'filename': upload.name,
            'media_type': mediaType,
            'size': bytes.length,
          },
        )
        .timeout(_timeout);
    final data = response.data;
    final prepared = data is Map ? data : null;
    final path = prepared?['path'];
    final token = prepared?['token'];
    final bucketName = prepared?['bucket'];
    if (path is! String || token is! String || bucketName is! String) {
      throw LetterIssue.invalid;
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
    return _client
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

  /// Turns the server's refusals into the app's letter issues.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (error) {
      if (letterIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }
}

String _mediaType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return 'application/octet-stream';
}

/// The issue behind a refusal from save_letter or transition_letter.
LetterIssue? letterIssueOf(PostgrestException error) => switch (error.code) {
  '42501' => LetterIssue.access,
  '22023' => LetterIssue.invalid,
  '23514' => LetterIssue.transition,
  _ => null,
};

/// A letter_requests row with its history, or null for a type or status this
/// version of the app does not know yet.
LetterRequest? letterFromRow(Map<String, dynamic> row) {
  final statuses = LetterStatus.values.asNameMap();
  final type = LetterType.values.asNameMap()[row['type_code']];
  final status = statuses[row['status']];
  if (type == null || status == null) return null;
  final identity = row['identity_snapshot'];
  String field(String key) =>
      identity is Map && identity[key] is String ? identity[key] as String : '';
  DateTime time(Object? value) => DateTime.parse(value as String).toLocal();
  final history = row['letter_status_history'];
  final attachment = row['attachment_objects'];
  final issued = row['issued_letters'];
  final issuedRow = issued is List && issued.isNotEmpty && issued.first is Map
      ? issued.first as Map
      : null;
  final steps = <LetterStep>[
    if (history is List)
      for (final step in history.whereType<Map<String, dynamic>>())
        if (statuses[step['status']] case final value?)
          (
            status: value,
            time: time(step['changed_at']),
            note: step['note'] as String? ?? '',
          ),
  ];
  // Steps written in one transaction share a time; the status order breaks
  // the tie, as a request only moves forward through its statuses.
  steps.sort((a, b) {
    final order = a.time.compareTo(b.time);
    return order != 0 ? order : a.status.index.compareTo(b.status.index);
  });
  // Requests from before save_letter may lack steps; the status column wins.
  if (steps.isEmpty || steps.last.status != status) {
    steps.add((
      status: status,
      time: time(row['updated_at'] ?? row['created_at']),
      note: '',
    ));
  }
  return LetterRequest(
    row['id'] as String,
    row['student_id'] as String,
    field('full_name'),
    field('nim'),
    field('program'),
    type,
    row['purpose'] as String,
    row['extra'] as String,
    attachment is Map &&
            attachment['filename'] is String &&
            attachment['size_bytes'] is num
        ? (
            name: attachment['filename'] as String,
            size: (attachment['size_bytes'] as num).toInt(),
          )
        : null,
    List.unmodifiable(steps),
    attachmentId: row['attachment_id'] as String?,
    issuedAttachmentId: issuedRow?['attachment_id'] as String?,
  );
}
