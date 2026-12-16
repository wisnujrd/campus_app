import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/attendance.dart';
import '../repositories/attendance_repository.dart';
import '../services/attendance_services.dart';
import '../services/device_location.dart';

final attendanceClockProvider = Provider<AttendanceClock>(
  (ref) => DateTime.now,
);
final qrProvider = Provider<QrService>(
  (ref) => ref.watch(mockDatabaseProvider).attendanceQr,
);
final deviceLocationProvider = Provider<LocationService>(
  (ref) => DeviceLocation(),
);

final attendanceDemoProvider = Provider<bool>((ref) => AppConfig.demoMode);
final Provider<AttendanceRepository> attendanceRepositoryProvider =
    Provider<AttendanceRepository>((ref) {
      final profile = ref.watch(currentProfileProvider);
      final role = ref.watch(sessionProvider);
      if (!ref.watch(attendanceDemoProvider)) {
        throw FeatureUnavailable('attendance');
      }
      if (profile == null || role == null) throw AttendanceIssue.unavailable;
      final db = ref.watch(mockDatabaseProvider);
      return MockAttendanceRepository(
        db,
        profile.id,
        role,
        ref.watch(attendanceClockProvider),
        ref.watch(qrProvider),
        changed: () => db.attendanceRevision.value++,
      );
    });

final attendanceReportsProvider =
    FutureProvider.autoDispose<Map<AttendanceClass, List<MeetingReport>>>((
      ref,
    ) async {
      final repo = ref.watch(attendanceRepositoryProvider);
      final revision = ref.watch(mockDatabaseProvider).attendanceRevision;
      void refresh() => ref.invalidateSelf();
      revision.addListener(refresh);
      ref.onDispose(() => revision.removeListener(refresh));
      return {for (final c in repo.classes()) c: repo.reports(c.id)};
    });

final attendanceTickProvider = StreamProvider.autoDispose<int>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (i) => i),
);
