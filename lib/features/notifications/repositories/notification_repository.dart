import '../../../shared/mock/mock_database.dart';
import '../models/campus_notice.dart';

/// The signed-in user's notices, newest first.
abstract interface class NotificationRepository {
  Future<List<CampusNotice>> list();
  Future<int> unread();

  /// Marks one unread notice of the user as read. False when the notice is
  /// someone else's, unknown or already read.
  Future<bool> mark(String id);
  Future<void> markAll();
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this.db, this.profile);
  final MockDatabase db;
  final String profile;

  List<CampusNotice> _own() =>
      db.notices.where((n) => n.recipient == profile).toList()
        ..sort((a, b) => b.time.compareTo(a.time));

  @override
  Future<List<CampusNotice>> list() async => _own();
  @override
  Future<int> unread() async => _own().where((n) => !n.read).length;
  @override
  Future<bool> mark(String id) async {
    final notice = _own().where((n) => n.id == id && !n.read).firstOrNull;
    if (notice == null) return false;
    notice.read = true;
    db.noticeRevision.value++;
    return true;
  }

  @override
  Future<void> markAll() async {
    for (final notice in _own()) {
      notice.read = true;
    }
    db.noticeRevision.value++;
  }
}
