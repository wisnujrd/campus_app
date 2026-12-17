import '../models/learning.dart';
import '../services/learning_storage.dart';
import 'learning_repository.dart';

/// Async E-Learning boundary used by the application page for both demo and
/// Supabase modes. The legacy synchronous repository stays alive for demo
/// dashboards and demo-only widgets.
abstract interface class ElearningRepository {
  bool get teacher;
  bool get demo;
  DateTime now();
  Future<List<LearningClass>> classes();
  Future<List<LearningItem>> items(String classId);
  Future<double> progress(String classId);
  Future<bool> studied(LearningItem item);
  Future<void> mark(LearningItem item);
  Future<LearningItem> save(LearningItem item, {LearningUpload? upload});
  Future<void> remove(LearningItem item);
  Future<Submission?> submission(LearningItem item);
  Future<void> submit(LearningItem item, LearningUpload upload);
  Future<List<SubmissionRow>> roster(LearningItem item);
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  );

  /// Returns a short-lived download URL in backend mode; demo returns null.
  Future<String?> fileUrl(String attachmentId);
}

class MockElearningRepository implements ElearningRepository {
  MockElearningRepository(this._repo, this._storage);
  final LearningRepository _repo;
  final LearningStorage _storage;

  @override
  bool get teacher => _repo.teacher;
  @override
  bool get demo => true;
  @override
  DateTime now() => _repo.now();
  @override
  Future<List<LearningClass>> classes() async => _repo.classes();
  @override
  Future<List<LearningItem>> items(String classId) async =>
      _repo.items(classId);
  @override
  Future<double> progress(String classId) async => _repo.progress(classId);
  @override
  Future<bool> studied(LearningItem item) async => _repo.studied(item);
  @override
  Future<void> mark(LearningItem item) async => _repo.mark(item);

  @override
  Future<LearningItem> save(LearningItem item, {LearningUpload? upload}) async {
    if (upload == null) return _repo.save(item);
    final file = _storage.stage(upload.name, upload.size);
    return _repo.save(
      LearningItem(
        id: item.id,
        classId: item.classId,
        kind: item.kind,
        meeting: item.meeting,
        title: item.title,
        body: item.body,
        updated: item.updated,
        published: item.published,
        format: item.format,
        attachment: file,
        attachmentId: item.attachmentId,
        url: item.url,
        deadline: item.deadline,
        maximum: item.maximum,
      ),
    );
  }

  @override
  Future<void> remove(LearningItem item) async => _repo.remove(item);
  @override
  Future<Submission?> submission(LearningItem item) async =>
      _repo.submission(item);

  @override
  Future<void> submit(LearningItem item, LearningUpload upload) async {
    _repo.submit(item, _storage.stage(upload.name, upload.size));
  }

  @override
  Future<List<SubmissionRow>> roster(LearningItem item) async =>
      _repo.roster(item);
  @override
  Future<void> grade(
    LearningItem item,
    String enrollment,
    double value,
    String feedback,
  ) async => _repo.grade(item, enrollment, value, feedback);
  @override
  Future<String?> fileUrl(String attachmentId) async => null;
}
