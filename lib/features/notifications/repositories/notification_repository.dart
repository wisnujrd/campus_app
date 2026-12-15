import '../../../shared/mock/mock_database.dart';
import '../models/campus_notice.dart';

abstract interface class NotificationRepository {
  List<CampusNotice> list();
  int get unread;
  bool mark(String id);
  void markAll();
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this.db, this.profile);
  final MockDatabase db;
  final String profile;

  @override
  List<CampusNotice> list() =>
      db.notices.where((n) => n.recipient == profile).toList()
        ..sort((a, b) => b.time.compareTo(a.time));
  @override
  int get unread => list().where((n) => !n.read).length;
  @override
  bool mark(String id) {
    final notice = list().where((n) => n.id == id).firstOrNull;
    if (notice == null) return false;
    if (!notice.read) {
      notice.read = true;
      db.noticeRevision.value++;
    }
    return true;
  }

  @override
  void markAll() {
    for (final notice in list()) {
      notice.read = true;
    }
    db.noticeRevision.value++;
  }
}
