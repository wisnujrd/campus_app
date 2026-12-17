import '../../../l10n/app_localizations.dart';
import '../models/attendance.dart';

String issueText(AppLocalizations l, Object? issue) => switch (issue) {
  AttendanceIssue.forbidden => l.attForbidden,
  AttendanceIssue.notEnrolled => l.attNotEnrolled,
  AttendanceIssue.invalidSettings => l.attInvalidSettings,
  AttendanceIssue.unplanned => l.attUnplanned,
  AttendanceIssue.futureMeeting => l.attFutureMeeting,
  AttendanceIssue.alreadyOpen => l.attAlreadyOpen,
  AttendanceIssue.closed => l.attClosed,
  AttendanceIssue.expired => l.attExpired,
  AttendanceIssue.invalidToken => l.attInvalidToken,
  AttendanceIssue.expiredToken => l.attExpiredToken,
  AttendanceIssue.outside => l.attOutsideError,
  AttendanceIssue.duplicate => l.attDuplicate,
  AttendanceIssue.denied => l.attDenied,
  AttendanceIssue.unsupported => l.attUnsupported,
  AttendanceIssue.locationOff => l.attLocationOff,
  AttendanceIssue.locationFailed => l.attLocationFailed,
  AttendanceIssue.cameraFailed => l.attCameraFailed,
  AttendanceIssue.inaccurateLocation => l.attInaccurateLocation,
  AttendanceIssue.staleLocation => l.attStaleLocation,
  _ => l.attUnavailable,
};
