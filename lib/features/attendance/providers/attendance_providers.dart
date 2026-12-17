import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/providers/mock_database_provider.dart';
import '../models/attendance.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/supabase_attendance_repository.dart';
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
        final client = ref.watch(supabaseClientProvider);
        if (client == null) throw FeatureUnavailable('attendance');
        if (profile == null || role == null) throw AttendanceIssue.unavailable;
        return SupabaseAttendanceRepository(
          client,
          ref.watch(attendanceClockProvider),
        );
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
      if (repo is SupabaseAttendanceRepository) {
        ref.watch(attendanceEventsProvider);
        return repo.overview();
      }
      final revision = ref.watch(mockDatabaseProvider).attendanceRevision;
      void refresh() => ref.invalidateSelf();
      revision.addListener(refresh);
      ref.onDispose(() => revision.removeListener(refresh));
      return {
        for (final c in await repo.classes()) c: await repo.reports(c.id),
      };
    });

final attendanceTickProvider = StreamProvider.autoDispose<int>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (i) => i),
);

final attendanceEventsProvider =
    StreamProvider.autoDispose<({bool connected, int revision})>((ref) {
      final repo = ref.watch(attendanceRepositoryProvider);
      if (repo is! SupabaseAttendanceRepository) return const Stream.empty();
      final changes = StreamController<({bool connected, int revision})>();
      var connected = false;
      var revision = 0;
      void refresh() {
        if (!changes.isClosed) {
          changes.add((connected: connected, revision: revision++));
        }
      }

      final channel = repo.client.channel(
        'attendance-overview:${repo.client.auth.currentUser?.id}',
      );
      for (final table in ['attendance_sessions', 'attendance_records']) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: table,
          callback: (_) => refresh(),
        );
      }
      channel.onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'attendance_sessions',
        callback: (_) => refresh(),
      );
      channel.subscribe((status, _) {
        connected = status == RealtimeSubscribeStatus.subscribed;
        refresh();
      });
      final fallback = Timer.periodic(
        const Duration(seconds: 15),
        (_) => refresh(),
      );
      ref.onDispose(() {
        fallback.cancel();
        unawaited(changes.close());
        unawaited(repo.client.removeChannel(channel));
      });
      return changes.stream;
    });

DateTime attendanceNow(WidgetRef ref) {
  final local = ref.watch(attendanceClockProvider)();
  final repository = ref.watch(attendanceRepositoryProvider);
  return repository is SupabaseAttendanceRepository
      ? local.add(repository.serverOffset)
      : local;
}

final _issuedQrProvider = FutureProvider.autoDispose
    .family<AttendanceQr, ({String id, int slot})>((ref, key) async {
      final repo = ref.watch(attendanceRepositoryProvider);
      if (repo is! SupabaseAttendanceRepository) {
        throw AttendanceIssue.unavailable;
      }
      final qr = await repo.issue(key.id);
      if (ref.mounted) {
        final remaining = qr.expiresAt.difference(repo.clock());
        final next = Timer(
          remaining + const Duration(milliseconds: 500),
          ref.invalidateSelf,
        );
        ref.onDispose(next.cancel);
      }
      return qr;
    });

AsyncValue<AttendanceQr> attendanceQr(
  WidgetRef ref,
  AttendanceSession session,
  DateTime now,
) {
  final repo = ref.watch(attendanceRepositoryProvider);
  if (repo is SupabaseAttendanceRepository) {
    final key = (id: session.id, slot: session.slot(now));
    final issued = ref.watch(_issuedQrProvider(key));
    final local = ref.watch(attendanceClockProvider)();
    final value = issued.asData?.value;
    return value != null && !local.isBefore(value.expiresAt)
        ? const AsyncLoading()
        : issued.whenData(
            (qr) => AttendanceQr(qr.value, qr.expiresAt.add(repo.serverOffset)),
          );
  }
  try {
    if (repo is! MockAttendanceRepository) throw AttendanceIssue.unavailable;
    final token = repo.displayToken(session.id);
    return AsyncData(AttendanceQr(token, session.tokenEnd(now)));
  } on AttendanceIssue catch (error, stack) {
    return AsyncError(error, stack);
  }
}
