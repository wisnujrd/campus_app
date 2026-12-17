import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/learning.dart';
import 'learning_storage.dart';

/// E-learning files in the private Storage buckets of the server.
///
/// The app names every object: `<class>/<uuid>.<ext>` in campus-materials and
/// campus-assignments, `<class>/<student>/<uuid>.<ext>` in
/// campus-submissions. Storage policies check that folder against the
/// signed-in account, and the name the user picked is kept in
/// attachment_objects. Downloads use signed links that expire after
/// [linkLifetime] seconds.
class SupabaseLearningStorage implements LearningStorage {
  SupabaseLearningStorage(this._client, {Random? random})
    : _random = random ?? Random.secure();
  final SupabaseClient _client;
  final Random _random;

  static const maxBytes = 10 * 1024 * 1024;
  static const linkLifetime = 60;
  static const _timeout = Duration(seconds: 60);

  /// Media types by extension, the same list as allowed_mime_types of the
  /// three e-learning buckets.
  static const types = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx':
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'odt': 'application/vnd.oasis.opendocument.text',
    'odp': 'application/vnd.oasis.opendocument.presentation',
    'ods': 'application/vnd.oasis.opendocument.spreadsheet',
    'zip': 'application/zip',
    'txt': 'text/plain',
    'csv': 'text/csv',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'mp4': 'video/mp4',
  };

  /// The lower-case extension of [name], or null.
  static String? extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    return dot <= 0 || dot == name.length - 1
        ? null
        : name.substring(dot + 1).toLowerCase();
  }

  @override
  LearningFile stage(String name, int size) {
    final clean = name.trim();
    if (clean.isEmpty ||
        clean.length > 200 ||
        clean.contains(RegExp(r'[/\\\x00-\x1f\x7f]')) ||
        size <= 0 ||
        size > maxBytes ||
        !types.containsKey(extensionOf(clean))) {
      throw LearningIssue.file;
    }
    return (name: clean, size: size);
  }

  @override
  String describe(LearningFile file) {
    final size = file.size;
    final shown = size < 1024
        ? '$size B'
        : size < 1024 * 1024
        ? '${(size / 1024).toStringAsFixed(1)} KB'
        : '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${file.name} · $shown';
  }

  /// Uploads a picked [file] into [folder] of [bucket] and returns the
  /// object path. Never overwrites an object.
  Future<String> upload(
    String bucket,
    String folder,
    LearningAttachment file,
  ) async {
    final extension = extensionOf(file.name);
    final type = types[extension];
    final read = file.read;
    if (type == null || read == null) throw LearningIssue.file;
    final bytes = await read();
    if (bytes.isEmpty || bytes.length > maxBytes) throw LearningIssue.file;
    final path = '$folder/${_name()}.$extension';
    await _client.storage
        .from(bucket)
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: type))
        .timeout(_timeout);
    return path;
  }

  /// A download link for an object the signed-in account may read.
  Future<Uri> link(String bucket, String path, String name) async => Uri.parse(
    await _client.storage
        .from(bucket)
        .createSignedUrl(
          path,
          linkLifetime,
          download: DownloadBehavior.named(name),
        )
        .timeout(_timeout),
  );

  /// Deletes objects this account uploaded that no attachment row names.
  Future<void> remove(String bucket, List<String> paths) async {
    if (paths.isEmpty) return;
    await _client.storage.from(bucket).remove(paths).timeout(_timeout);
  }

  /// A random version 4 UUID for an object name.
  String _name() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [
      for (final b in bytes) b.toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
