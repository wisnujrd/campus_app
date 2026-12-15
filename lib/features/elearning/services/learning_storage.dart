import '../models/learning.dart';

abstract interface class LearningStorage {
  LearningFile stage(String name, int size);
  String describe(LearningFile file);
}

class MockLearningStorage implements LearningStorage {
  static const maxBytes = 10 * 1024 * 1024;
  @override
  LearningFile stage(String name, int size) {
    if (name.trim().isEmpty || size <= 0 || size > maxBytes) {
      throw LearningIssue.invalid;
    }
    return (name: name.trim(), size: size);
  }

  @override
  String describe(LearningFile file) => '${file.name} · ${file.size} B';
}
