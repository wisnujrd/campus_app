import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../l10n/app_localizations.dart';
import '../models/attendance.dart';
import '../services/device_location.dart';
import 'attendance_messages.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool _done = false;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget failure(AttendanceIssue issue) => Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          issueText(l, issue),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.scanQr)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Text(l.attScan, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ColoredBox(
                        color: Colors.black,
                        child: !supportsDeviceAttendance
                            ? failure(AttendanceIssue.unsupported)
                            : MobileScanner(
                                placeholderBuilder: (_) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                errorBuilder: (_, error) =>
                                    failure(switch (error.errorCode) {
                                      MobileScannerErrorCode.permissionDenied =>
                                        AttendanceIssue.denied,
                                      MobileScannerErrorCode.unsupported =>
                                        AttendanceIssue.unsupported,
                                      _ => AttendanceIssue.cameraFailed,
                                    }),
                                onDetect: (capture) {
                                  if (_done ||
                                      !mounted ||
                                      ModalRoute.of(context)?.isCurrent !=
                                          true) {
                                    return;
                                  }
                                  final value = capture.barcodes
                                      .where(
                                        (b) => b.format == BarcodeFormat.qrCode,
                                      )
                                      .firstOrNull
                                      ?.rawValue;
                                  if (value == null) return;
                                  _done = true;
                                  Navigator.pop(context, value);
                                },
                              ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.cancel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
