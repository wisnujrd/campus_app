import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/attendance.dart';
import 'attendance_services.dart';

bool get supportsDeviceAttendance =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.android;

class DeviceLocation implements LocationService {
  @override
  Future<Coordinates> locate() async {
    if (!supportsDeviceAttendance) throw AttendanceIssue.unsupported;
    try {
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw AttendanceIssue.locationOff;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          throw AttendanceIssue.denied;
        }
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return Coordinates(
        pos.latitude,
        pos.longitude,
        accuracy: pos.accuracy,
        sampledAt: pos.timestamp,
      );
    } on AttendanceIssue {
      rethrow;
    } on PermissionDeniedException {
      throw AttendanceIssue.denied;
    } on LocationServiceDisabledException {
      throw AttendanceIssue.locationOff;
    } on UnsupportedError {
      throw AttendanceIssue.unsupported;
    } catch (_) {
      throw AttendanceIssue.locationFailed;
    }
  }
}
