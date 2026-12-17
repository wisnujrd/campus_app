import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/models/user_role.dart';
import '../models/learning.dart';
import '../services/supabase_learning_storage.dart';
import 'learning_repository.dart';

/// E-learning on the server.
///
/// Reads go through RLS: a student sees the published items of classes they
/// are enrolled in with their own progress and submissions, a lecturer every
/// item and submission of the classes they teach. Writes go through the
/// learning RPCs, which check role, class, deadline and grading again. A file
/// is uploaded first and registered by register_learning_file; when the save
/// or submit that needs it fails, it is discarded again. Files an item or a
/// submission no longer uses are deleted after the RPC releases them.
class SupabaseLearningRepository implements LearningRepository {
  SupabaseLearningRepository(
    this._client,
    this.profile,
    this.role,
    this.clock,
    this.storage,
  );
  final SupabaseClient _client;
  final String profile;
  final UserRole role;
  final DateTime Function() clock;
  @override
  final SupabaseLearningStorage storage;

  static const _timeout = Duration(seconds: 20);
  static const _file =
      'attachment_objects(id,bucket,object_path,filename,media_type,size_bytes)';
  static const _submission =
      'assignment_id,enrollment_id,submitted_at,score,feedback,$_file';
  static const submissionsBucket = 'campus-submissions';

  @override
  bool get teacher => role == UserRole.lecturer;
  @override
  bool get simulated => false;
  @override
  DateTime now() => clock();

  @override
  Future<LearningBoard> board() => _guard(() async {
    final classes = await _classes();
    if (classes.isEmpty) return const LearningBoard(classes: [], items: []);
    final ids = [for (final c in classes) c.id];
    final rows = await Future.wait([
      _client
          .from('learning_materials')
          .select(
            'id,class_id,title,description,kind,external_url,published_at,'
            'class_meetings(number),$_file',
          )
          .inFilter('class_id', ids)
          .timeout(_timeout),
      _client
          .from('assignments')
          .select(
            'id,class_id,title,instructions,max_score,due_at,published_at,'
            'class_meetings(number),$_file',
          )
          .inFilter('class_id', ids)
          .timeout(_timeout),
      _client
          .from('class_announcements')
          .select('id,class_id,title,body,published_at,class_meetings(number)')
          .inFilter('class_id', ids)
          .timeout(_timeout),
      _client
          .from('assignment_submissions')
          .select(_submission)
          .inFilter('class_id', ids)
          .timeout(_timeout),
      teacher
          ? _client
                .from('class_enrollments')
                .select('class_id')
                .inFilter('class_id', ids)
                .timeout(_timeout)
          : _client
                .from('learning_progress')
                .select('material_id')
                .inFilter('class_id', ids)
                .timeout(_timeout),
    ]);
    final submissions = <String, List<Submission>>{};
    for (final row in rows[3]) {
      final submission = submissionFromRow(row);
      (submissions[submission.itemId] ??= []).add(submission);
    }
    final sizes = <String, int>{};
    if (teacher) {
      for (final row in rows[4]) {
        final id = row['class_id'] as String;
        sizes[id] = (sizes[id] ?? 0) + 1;
      }
    }
    return LearningBoard(
      classes: classes,
      items: [
        for (final row in rows[0])
          if (materialFromRow(row) case final item?) item,
        for (final row in rows[1])
          if (assignmentFromRow(row) case final item?) item,
        for (final row in rows[2])
          if (announcementFromRow(row) case final item?) item,
      ],
      studied: {
        if (!teacher)
          for (final row in rows[4]) row['material_id'] as String,
      },
      submissions: submissions,
      rosterSizes: sizes,
    );
  });

  /// The signed-in account's classes in the active semester.
  Future<List<LearningClass>> _classes() async {
    final links =
        await (teacher
                ? _client
                      .from('class_lecturers')
                      .select('class_id')
                      .eq('lecturer_id', profile)
                : _client
                      .from('class_enrollments')
                      .select('class_id')
                      .eq('student_id', profile))
            .timeout(_timeout);
    final ids = {for (final row in links) row['class_id'] as String};
    if (ids.isEmpty) return const [];
    final rows = await _client
        .from('course_classes')
        .select(
          'id,section,semesters(active),courses(code,name,credits),'
          'class_lecturers(lecturers(profiles!lecturers_id_fkey(full_name)))',
        )
        .inFilter('id', ids.toList())
        .timeout(_timeout);
    return [
      for (final row in rows)
        if (classFromRow(row) case final course?) course,
    ]..sort((a, b) => a.code.compareTo(b.code));
  }

  @override
  Future<List<SubmissionRow>> roster(LearningItem item) => _guard(() async {
    if (!teacher) throw LearningIssue.forbidden;
    if (item.kind != LearningKind.assignment) throw LearningIssue.invalid;
    final rows = await Future.wait([
      _client
          .from('class_enrollments')
          .select('id,student_id')
          .eq('class_id', item.classId)
          .timeout(_timeout),
      _client
          .from('assignment_submissions')
          .select(_submission)
          .eq('assignment_id', item.id)
          .timeout(_timeout),
    ]);
    final students = [for (final row in rows[0]) row['student_id'] as String];
    final names = students.isEmpty
        ? const <Map<String, dynamic>>[]
        : await _client
              .from('profiles')
              .select('id,full_name')
              .inFilter('id', students)
              .timeout(_timeout);
    final nameOf = {
      for (final row in names) row['id'] as String: row['full_name'] as String,
    };
    final byEnrollment = {
      for (final row in rows[1])
        row['enrollment_id'] as String: submissionFromRow(row),
    };
    return [
      for (final row in rows[0])
        (
          id: row['id'] as String,
          name: nameOf[row['student_id']] ?? '',
          submission: byEnrollment[row['id']],
        ),
    ]..sort((a, b) => a.name.compareTo(b.name));
  });

  @override
  Future<void> mark(LearningItem item) => _guard(() async {
    if (teacher || item.kind != LearningKind.material) {
      throw LearningIssue.forbidden;
    }
    await _client
        .rpc<bool>(
          'mark_learning_material',
          params: {'target_material': item.id},
        )
        .timeout(_timeout);
  });

  @override
  Future<LearningItem> save(LearningItem item) => _guard(() async {
    if (!teacher) throw LearningIssue.forbidden;
    if (!validLearningItem(item)) throw LearningIssue.invalid;
    final bucket = bucketOf(item.kind);
    var attachment = item.attachment;
    LearningAttachment? uploaded;
    if (attachment != null && attachment.pending) {
      if (bucket == null) throw LearningIssue.invalid;
      attachment = uploaded = await _store(bucket, item.classId, attachment);
    }
    try {
      final saved = await _client
          .rpc<Map<String, dynamic>>(
            'save_learning_item',
            params: {
              'target_item': item.id.isEmpty ? null : item.id,
              'item_kind': item.kind.name,
              'target_class': item.classId,
              'meeting_number': item.meeting,
              'item_title': item.title,
              'item_body': item.body,
              'material_format': item.kind == LearningKind.material
                  ? item.format.name
                  : null,
              'item_link': item.kind == LearningKind.material
                  ? item.url?.toString()
                  : null,
              'item_attachment': attachment?.id,
              'item_due': item.kind == LearningKind.assignment
                  ? item.deadline!.toUtc().toIso8601String()
                  : null,
              'item_maximum': item.kind == LearningKind.assignment
                  ? item.maximum
                  : null,
              'item_publish': item.published,
            },
          )
          .timeout(_timeout);
      if (saved['released'] case final String path) {
        await _forget(bucket!, path);
      }
      return LearningItem(
        id: saved['id'] as String,
        classId: item.classId,
        kind: item.kind,
        meeting: item.meeting,
        title: item.title.trim(),
        body: item.body.trim(),
        updated: now(),
        published: item.published,
        format: item.format,
        attachment: attachment,
        url: item.url,
        deadline: item.deadline,
        maximum: item.maximum,
      );
    } catch (_) {
      if (uploaded != null) await _discard(uploaded);
      rethrow;
    }
  });

  @override
  Future<void> remove(LearningItem item) => _guard(() async {
    if (!teacher) throw LearningIssue.forbidden;
    final released = await _client
        .rpc<String?>(
          'delete_learning_item',
          params: {'item_kind': item.kind.name, 'target_item': item.id},
        )
        .timeout(_timeout);
    final bucket = bucketOf(item.kind);
    if (released != null && bucket != null) await _forget(bucket, released);
  });

  @override
  Future<void> submit(LearningItem item, LearningAttachment file) =>
      _guard(() async {
        if (teacher || item.kind != LearningKind.assignment) {
          throw LearningIssue.forbidden;
        }
        if (!file.pending) throw LearningIssue.invalid;
        if (item.deadline != null && now().isAfter(item.deadline!)) {
          throw LearningIssue.deadline;
        }
        final stored = await _store(
          submissionsBucket,
          '${item.classId}/$profile',
          file,
        );
        try {
          final released = await _client
              .rpc<String?>(
                'submit_assignment',
                params: {
                  'target_assignment': item.id,
                  'submission_attachment': stored.id,
                },
              )
              .timeout(_timeout);
          if (released != null) await _forget(submissionsBucket, released);
        } catch (_) {
          await _discard(stored);
          rethrow;
        }
      });

  @override
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  ) => _guard(() async {
    if (!teacher) throw LearningIssue.forbidden;
    if (!value.isFinite || value < 0 || value > item.maximum) {
      throw LearningIssue.invalid;
    }
    await _client
        .rpc<void>(
          'grade_submission',
          params: {
            'target_assignment': item.id,
            'target_enrollment': enrollment,
            'submission_score': value,
            'submission_feedback': feedback,
          },
        )
        .timeout(_timeout);
  });

  @override
  Future<Uri?> download(LearningAttachment file) => _guard(() async {
    final bucket = file.bucket, path = file.path;
    if (bucket == null || path == null) throw LearningIssue.forbidden;
    return storage.link(bucket, path, file.name);
  });

  /// Uploads and registers a picked file. An object whose registration
  /// fails is deleted again.
  Future<LearningAttachment> _store(
    String bucket,
    String folder,
    LearningAttachment file,
  ) async {
    final path = await storage.upload(bucket, folder, file);
    try {
      final id = await _client
          .rpc<String>(
            'register_learning_file',
            params: {
              'target_bucket': bucket,
              'target_path': path,
              'file_name': file.name,
            },
          )
          .timeout(_timeout);
      return LearningAttachment(
        file.name,
        file.size,
        id: id,
        bucket: bucket,
        path: path,
      );
    } catch (_) {
      await _forget(bucket, path);
      rethrow;
    }
  }

  /// Undoes [_store] after a failed save or submit.
  Future<void> _discard(LearningAttachment file) async {
    try {
      await _client
          .rpc<String?>(
            'discard_learning_file',
            params: {'target_attachment': file.id},
          )
          .timeout(_timeout);
    } catch (_) {
      // The row stays registered to its uploader and harms nothing.
      return;
    }
    await _forget(file.bucket!, file.path!);
  }

  /// Deletes an object no attachment row names any more. A leftover object
  /// is readable only by its uploader and the class lecturer.
  Future<void> _forget(String bucket, String path) async {
    try {
      await storage.remove(bucket, [path]);
    } catch (_) {}
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (error) {
      if (learningIssueOf(error) case final issue?) throw issue;
      rethrow;
    } on StorageException catch (error) {
      if (learningStorageIssueOf(error) case final issue?) throw issue;
      rethrow;
    }
  }
}

/// The bucket for files of [kind], or null for announcements.
String? bucketOf(LearningKind kind) => switch (kind) {
  LearningKind.material => 'campus-materials',
  LearningKind.assignment => 'campus-assignments',
  LearningKind.announcement => null,
};

/// The checks the demo store makes before saving, run before anything is
/// uploaded. The server checks again.
bool validLearningItem(LearningItem item) {
  final url = item.url;
  return item.title.trim().isNotEmpty &&
      item.body.trim().isNotEmpty &&
      item.meeting >= 1 &&
      item.meeting <= 16 &&
      (url == null ||
          ['http', 'https'].contains(url.scheme) && url.host.isNotEmpty) &&
      !(item.kind == LearningKind.material &&
          (item.format == MaterialKind.link ||
              item.format == MaterialKind.video) &&
          url == null) &&
      !(item.kind == LearningKind.assignment &&
          (item.deadline == null ||
              !item.maximum.isFinite ||
              item.maximum <= 0)) &&
      !(item.kind == LearningKind.announcement && item.attachment != null);
}

/// The issue behind a refusal from the learning RPCs.
LearningIssue? learningIssueOf(PostgrestException error) =>
    switch (error.code) {
      '42501' => LearningIssue.forbidden,
      '22023' => LearningIssue.invalid,
      '23514' => switch (error.message) {
        'assignment_closed' => LearningIssue.deadline,
        'submission_graded' => LearningIssue.graded,
        'learning_item_in_use' => LearningIssue.inUse,
        _ => LearningIssue.invalid,
      },
      _ => null,
    };

/// The issue behind a refusal from Storage: a type or size the bucket does
/// not accept, or a path the account may not use.
LearningIssue? learningStorageIssueOf(StorageException error) =>
    switch (error.statusCode) {
      '413' || '415' => LearningIssue.file,
      '403' || '404' => LearningIssue.forbidden,
      _ => null,
    };

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;
final _never = DateTime.fromMillisecondsSinceEpoch(0);
int? _meeting(Object? row) =>
    row is Map && row['number'] is num ? (row['number'] as num).toInt() : null;

/// A course_classes row with its course, semester and lecturers, or null
/// for a class outside the active semester.
LearningClass? classFromRow(Map<String, dynamic> row) {
  final semester = row['semesters'];
  final course = row['courses'];
  if (semester is! Map || semester['active'] != true || course is! Map) {
    return null;
  }
  final lecturers = row['class_lecturers'];
  final names = <String>[
    if (lecturers is List)
      for (final link in lecturers)
        if (link case {
          'lecturers': {'profiles': {'full_name': final String n}},
        })
          n,
  ]..sort();
  return (
    id: row['id'] as String,
    title: course['name'] as String,
    code: course['code'] as String,
    lecturer: names.join(', '),
    credits: (course['credits'] as num).toInt(),
    section: row['section'] as String,
  );
}

/// An attachment_objects row, or null when there is none.
LearningAttachment? attachmentFromRow(Object? row) => row is Map
    ? LearningAttachment(
        row['filename'] as String,
        (row['size_bytes'] as num).toInt(),
        id: row['id'] as String,
        bucket: row['bucket'] as String,
        path: row['object_path'] as String,
        type: row['media_type'] as String?,
      )
    : null;

/// A learning_materials row, or null for a format this version does not know.
LearningItem? materialFromRow(Map<String, dynamic> row) {
  final meeting = _meeting(row['class_meetings']);
  final format = MaterialKind.values.asNameMap()[row['kind']];
  if (meeting == null || format == null) return null;
  final published = _time(row['published_at']);
  final link = row['external_url'] as String?;
  return LearningItem(
    id: row['id'] as String,
    classId: row['class_id'] as String,
    kind: LearningKind.material,
    meeting: meeting,
    title: row['title'] as String,
    body: row['description'] as String,
    updated: published ?? _never,
    published: published != null,
    format: format,
    attachment: attachmentFromRow(row['attachment_objects']),
    url: link == null ? null : Uri.tryParse(link),
  );
}

/// An assignments row.
LearningItem? assignmentFromRow(Map<String, dynamic> row) {
  final meeting = _meeting(row['class_meetings']);
  final due = _time(row['due_at']);
  if (meeting == null || due == null) return null;
  final published = _time(row['published_at']);
  return LearningItem(
    id: row['id'] as String,
    classId: row['class_id'] as String,
    kind: LearningKind.assignment,
    meeting: meeting,
    title: row['title'] as String,
    body: row['instructions'] as String,
    updated: published ?? _never,
    published: published != null,
    attachment: attachmentFromRow(row['attachment_objects']),
    deadline: due,
    maximum: (row['max_score'] as num).toDouble(),
  );
}

/// A class_announcements row.
LearningItem? announcementFromRow(Map<String, dynamic> row) {
  final meeting = _meeting(row['class_meetings']);
  if (meeting == null) return null;
  final published = _time(row['published_at']);
  return LearningItem(
    id: row['id'] as String,
    classId: row['class_id'] as String,
    kind: LearningKind.announcement,
    meeting: meeting,
    title: row['title'] as String,
    body: row['body'] as String,
    updated: published ?? _never,
    published: published != null,
  );
}

/// An assignment_submissions row. A file row hidden from the reader leaves
/// a submission without a downloadable file.
Submission submissionFromRow(Map<String, dynamic> row) => Submission(
  row['assignment_id'] as String,
  row['enrollment_id'] as String,
  attachmentFromRow(row['attachment_objects']) ??
      const LearningAttachment('', 0),
  DateTime.parse(row['submitted_at'] as String).toLocal(),
  score: (row['score'] as num?)?.toDouble(),
  feedback: row['feedback'] as String?,
);
