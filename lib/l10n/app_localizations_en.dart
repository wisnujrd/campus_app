// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get learnLockedAssignment =>
      'This assignment has submissions. Instructions, attachment, maximum score, and publication are locked. The deadline can be extended.';

  @override
  String get learnFileLimit =>
      'Choose a PDF, PNG/JPG image, TXT, ZIP, or modern Office document up to 10 MiB.';

  @override
  String get learnInvalidFields =>
      'Check the title, content, attachment, link, deadline, and maximum score.';

  @override
  String get learnFileFailed =>
      'The attachment is unavailable. Check your connection or select the file again.';

  @override
  String get learnBackendError =>
      'E-Learning could not load or save. Try again.';

  @override
  String get learnGeneral => 'General class material';

  @override
  String get learnSaving => 'Saving?';

  @override
  String get learnNoClasses =>
      'E-Learning classes appear after lecturer assignment or enrollment.';

  @override
  String get learnToGrade => 'Needs grading';

  @override
  String get learnWithdraw => 'Withdraw publication';

  @override
  String get learnWithdrawHint =>
      'Students will no longer see this item. Its data and history are retained.';

  @override
  String get learnPlan => 'Learning plan';

  @override
  String get plannerSearch => 'Search classes';

  @override
  String get attNotPresent => 'Not yet present';

  @override
  String get plannerKrsReady => 'Lecturer accepted ? KRS rules apply';

  @override
  String get plannerKrsWaiting => 'Awaiting lecturer for course selection';

  @override
  String get plannerClass => 'Class information';

  @override
  String get plannerCreate => 'Create class';

  @override
  String get plannerReview => 'Review and save';

  @override
  String get plannerRequired => 'Required';

  @override
  String get plannerContinue => 'Continue';

  @override
  String get plannerSemesterError => 'A meeting date is outside the semester.';

  @override
  String get plannerDuplicate =>
      'This section already exists for the course and term.';

  @override
  String get plannerAfterSave =>
      'After saving the class, propose a teaching assignment.';

  @override
  String get attUnplanned => 'An administrator has not scheduled this meeting.';

  @override
  String get attFutureMeeting => 'Attendance cannot open for a future meeting.';

  @override
  String get attReopen => 'Reopen attendance';

  @override
  String get assignmentTitle => 'Teaching assignments';

  @override
  String get assignmentPending => 'Awaiting lecturer confirmation';

  @override
  String get assignmentAccepted => 'Accepted';

  @override
  String get assignmentRejected => 'Rejection requested';

  @override
  String get assignmentApproved => 'Rejection approved';

  @override
  String get assignmentReconsider => 'Confirm again';

  @override
  String get assignmentUnassigned => 'Unassigned';

  @override
  String get assignmentReason => 'Reason or note';

  @override
  String get assignmentConflict =>
      'The schedule conflicts with another meeting.';

  @override
  String get assignmentAccept => 'Accept class';

  @override
  String get assignmentReject => 'Request rejection';

  @override
  String get assignmentApprove => 'Approve rejection';

  @override
  String get assignmentReturn => 'Request confirmation again';

  @override
  String get meetingPreview => 'Meeting preview';

  @override
  String get meetingCount => 'Number of meetings';

  @override
  String get meetingTopic => 'Learning topic';

  @override
  String get meetingDescription => 'Learning description';

  @override
  String get meetingInvalid =>
      'Check the date, weekday (1?7), times, and meeting count (1?52).';

  @override
  String get adminStatus => 'Status';

  @override
  String get adminUsers => 'Academic users';

  @override
  String get adminMaster => 'Master data';

  @override
  String get adminMonitor => 'Class monitoring';

  @override
  String get adminAnnouncements => 'Administrative announcements';

  @override
  String get adminActivity => 'Administrative activity';

  @override
  String get adminError =>
      'Check the fields, relationships, duplicates or access.';

  @override
  String get adminName => 'Name';

  @override
  String get adminId => 'Identifier';

  @override
  String get adminParent => 'Parent ID';

  @override
  String get adminFaculty => 'Faculty';

  @override
  String get adminYear => 'Academic year';

  @override
  String get adminCurriculum => 'Curriculum';

  @override
  String get adminCourse => 'Course';

  @override
  String get adminSection => 'Class code';

  @override
  String get adminCapacity => 'Capacity';

  @override
  String get adminPrereq => 'Prerequisite';

  @override
  String get adminStart => 'Start (HH:mm)';

  @override
  String get adminEnd => 'End (HH:mm)';

  @override
  String get adminDay => 'Day (1–5)';

  @override
  String get adminDisable => 'Deactivate';

  @override
  String get adminEnable => 'Activate';

  @override
  String get adminInactive => 'Inactive';

  @override
  String get adminAmount => 'Amount in rupiah';

  @override
  String get adminConfirm => 'Confirm administrative action';

  @override
  String get adminValidation => 'Revalidated on approval';

  @override
  String get adminFilter => 'Search name, code or status';

  @override
  String get adminPaidSummary => 'Total paid bills';

  @override
  String get adminTarget => 'Recipients';

  @override
  String get adminActiveSemester => 'Active semester';

  @override
  String get adminEnrollment => 'Enrolled';

  @override
  String get adminRecords => 'Attendance records';

  @override
  String get profileCohort => 'Entry year';

  @override
  String get profileProgram => 'Study program';

  @override
  String get profileTerm => 'Semester';

  @override
  String get profileTeaching => 'Assigned classes';

  @override
  String get profileAbout => 'About KampusOne';

  @override
  String get profileReadOnly =>
      'Academic details are managed by the institution.';

  @override
  String get dashAcademic => 'Academic overview';

  @override
  String get dashLetter => 'Latest letter request';

  @override
  String get dashTasks => 'Submissions awaiting grading';

  @override
  String get dashSessions => 'Active attendance sessions';

  @override
  String get dashPlanMissing => 'No study plan';

  @override
  String get scheduleDetail => 'Schedule details';

  @override
  String get letterActive => 'Certificate of active enrollment';

  @override
  String get letterInternship => 'Internship introduction letter';

  @override
  String get letterScholarship => 'Scholarship recommendation';

  @override
  String get letterActiveHelp => 'For proof of active enrollment';

  @override
  String get letterInternshipHelp =>
      'For an introduction to an internship host';

  @override
  String get letterScholarshipHelp => 'To support a scholarship application';

  @override
  String get letterPurpose => 'Purpose of letter';

  @override
  String get letterExtra => 'Destination or supporting information';

  @override
  String get letterSend => 'Submit request';

  @override
  String get letterHistory => 'Letter history';

  @override
  String get letterNote => 'Review note';

  @override
  String get letterReview => 'Under review';

  @override
  String get letterRevision => 'Revision required';

  @override
  String get letterApprove => 'Approved';

  @override
  String get letterReject => 'Rejected';

  @override
  String get letterIssued => 'Issued';

  @override
  String get letterCancelled => 'Cancelled';

  @override
  String get letterSubmitted => 'Submitted';

  @override
  String get letterDocument => 'View document';

  @override
  String get letterDemo => 'DEMO DOCUMENT · NOT AN OFFICIAL LETTER';

  @override
  String get letterError => 'Check the fields, access or request status.';

  @override
  String get letterConfirm => 'Submit this request?';

  @override
  String get letterEmpty => 'No letter requests yet.';

  @override
  String get noticeEmpty => 'No notifications yet.';

  @override
  String get noticeUnread => 'Unread';

  @override
  String get noticeRead => 'Read';

  @override
  String get noticeAll => 'All';

  @override
  String get noticeMarkAll => 'Mark all as read';

  @override
  String get noticeMissing => 'The referenced item is no longer available.';

  @override
  String get noticePlan => 'Study plan submitted';

  @override
  String get noticeSession => 'Attendance session opened';

  @override
  String get noticeAttendance => 'Attendance recorded';

  @override
  String get noticePayment => 'Payment status updated';

  @override
  String get noticePublished => 'Class activity published';

  @override
  String get noticeDeadline => 'Assignment deadline approaching';

  @override
  String get noticeFeedback => 'Assignment feedback available';

  @override
  String get noticeGrades => 'Academic grades published';

  @override
  String get learnMaterial => 'Material';

  @override
  String get learnTask => 'Assignment';

  @override
  String get learnAnnouncement => 'Class announcement';

  @override
  String get learnMeeting => 'Meeting';

  @override
  String get learnProgress => 'Learning progress';

  @override
  String get learnDeadline => 'Deadline';

  @override
  String get learnUpcoming => 'Assignments due soon';

  @override
  String get learnTitle => 'Title';

  @override
  String get learnBody => 'Content or instructions';

  @override
  String get learnAttachment => 'Choose attachment';

  @override
  String get learnSubmit => 'Submit assignment';

  @override
  String get learnReplace => 'Replace submission';

  @override
  String get learnGraded => 'Graded';

  @override
  String get learnSubmitted => 'Submitted';

  @override
  String get learnMissing => 'Not submitted';

  @override
  String get learnLate => 'Past deadline';

  @override
  String get learnFeedback => 'Feedback';

  @override
  String get learnScore => 'Score';

  @override
  String get learnMaximum => 'Maximum score';

  @override
  String get learnGrade => 'Grade submission';

  @override
  String get learnMark => 'Mark as studied';

  @override
  String get learnStudied => 'Studied';

  @override
  String get learnDraft => 'Draft';

  @override
  String get learnPublish => 'Publish';

  @override
  String get learnDocument => 'Document';

  @override
  String get learnLink => 'Link';

  @override
  String get learnVideo => 'External video';

  @override
  String get learnText => 'Text';

  @override
  String get learnDownload => 'Simulate download';

  @override
  String get learnMockFile => 'Demo mode · Only file metadata is stored.';

  @override
  String get learnError =>
      'Check the fields or class access. Demo files are limited to 10 MiB.';

  @override
  String get learnDelete => 'Delete this item?';

  @override
  String get learnAll => 'All classes';

  @override
  String get learnHasTasks => 'With assignments';

  @override
  String get learnEmpty => 'No activity yet.';

  @override
  String get learnAdd => 'Add';

  @override
  String get learnEdit => 'Edit';

  @override
  String get learnRoster => 'Student submissions';

  @override
  String get learnDone => 'Saved';

  @override
  String get learnUnavailable =>
      'E-Learning is available to student and lecturer demo accounts.';

  @override
  String get payDemo =>
      'Tuition simulation. Use the demo controls to test transaction outcomes.';

  @override
  String get payEmpty => 'No tuition bills.';

  @override
  String get payDue => 'Due date';

  @override
  String get payBill => 'Bill details';

  @override
  String get payUnpaid => 'Unpaid';

  @override
  String get payPaid => 'Paid';

  @override
  String get payVa => 'Demo virtual account';

  @override
  String get payQris => 'Demo QRIS';

  @override
  String get payConfirm => 'Create a demo transaction?';

  @override
  String get payHistory => 'Transaction history';

  @override
  String get payReceipt => 'Demo payment receipt';

  @override
  String get payCheck => 'Check status';

  @override
  String get paySuccessDemo => 'Simulate success';

  @override
  String get payFailDemo => 'Simulate failure';

  @override
  String get payCancel => 'Cancel transaction';

  @override
  String get payCancelConfirm => 'Cancel this transaction?';

  @override
  String get payPending => 'Pending';

  @override
  String get paySuccess => 'Successful';

  @override
  String get payFailed => 'Failed';

  @override
  String get payExpired => 'Expired';

  @override
  String get payCancelled => 'Cancelled';

  @override
  String get payVaHelp =>
      'Use this DEMO reference with the simulation controls. It cannot receive transfers.';

  @override
  String get payQrHelp =>
      'This QRIS flow is simulated. Use the demo controls to complete it.';

  @override
  String get payError =>
      'The transaction is unavailable or its status has changed.';

  @override
  String get payNoHistory => 'No transactions yet.';

  @override
  String get payServer =>
      'Bills from campus records. Online payment is not connected to the server yet.';

  @override
  String get attProject => 'Projector mode';

  @override
  String get attExitProject => 'Exit projector mode';

  @override
  String get attBackend => 'Attendance is synced through Supabase.';

  @override
  String get attPolling =>
      'Realtime is disconnected. Data refreshes every 15 seconds.';

  @override
  String get attDemo =>
      'Local demo · Data stays in this app until restart. Validation runs on the client.';

  @override
  String get attOpen => 'Open session';

  @override
  String get attClose => 'Close session';

  @override
  String get attMeeting => 'Meeting';

  @override
  String get attMinutes => 'Duration (minutes)';

  @override
  String get attRadius => 'Radius (meters)';

  @override
  String get attLat => 'Latitude';

  @override
  String get attLon => 'Longitude';

  @override
  String get attUseLocation => 'Use device location';

  @override
  String get attPoint =>
      'Initial coordinates are examples. Set the center for this class.';

  @override
  String get attEmpty => 'No active sessions.';

  @override
  String get attHistory => 'Attendance history';

  @override
  String get attRecap => 'Meeting reports';

  @override
  String get attPresent => 'Present';

  @override
  String get attNone => 'No record';

  @override
  String get attEnded => 'Ended';

  @override
  String get attSession => 'Session remaining';

  @override
  String get attCode => 'QR refresh in';

  @override
  String get attInside => 'Simulate QR · Inside radius';

  @override
  String get attOutside => 'Simulate QR · Outside radius';

  @override
  String get attDevice => 'Device camera and location';

  @override
  String get attDemoMode => 'Simulation';

  @override
  String get attDeviceMode => 'Device';

  @override
  String get attScan =>
      'Point the camera at this session’s QR. Device location will be checked after scanning.';

  @override
  String get attSuccess => 'Attendance recorded.';

  @override
  String get attNoHistory => 'No meetings with attendance sessions yet.';

  @override
  String get attForbidden => 'You are not assigned to this class.';

  @override
  String get attNotEnrolled => 'You are not enrolled in this class.';

  @override
  String get attInvalidSettings =>
      'Check coordinates, duration of 1–1440 minutes and radius above 0 up to 10,000 m.';

  @override
  String get attAlreadyOpen => 'This class already has an active session.';

  @override
  String get attClosed => 'The session is closed.';

  @override
  String get attExpired => 'The session has expired.';

  @override
  String get attInvalidToken => 'QR does not match this session.';

  @override
  String get attExpiredToken => 'QR expired. Scan the current code.';

  @override
  String get attOutsideError => 'Location is outside the class radius.';

  @override
  String get attDuplicate => 'Already checked in for this meeting.';

  @override
  String get attDenied =>
      'Permission denied. Allow access in device or browser settings.';

  @override
  String get attUnsupported =>
      'This device or browser does not support this feature.';

  @override
  String get attLocationOff => 'Turn on device location services.';

  @override
  String get attInaccurateLocation =>
      'Location accuracy is too low. Try again near a window or outdoors.';

  @override
  String get attStaleLocation =>
      'The location sample is too old. Scan the QR again.';

  @override
  String get attLocationFailed =>
      'Location unavailable. Check permissions, GPS or HTTPS.';

  @override
  String get attCameraFailed =>
      'Camera unavailable. Check camera access and HTTPS.';

  @override
  String get attUnavailable =>
      'Attendance unavailable. Use demo mode and sign in again.';

  @override
  String get attLive => 'Active sessions';

  @override
  String get attClass => 'Class';

  @override
  String get attRetry => 'Retry';

  @override
  String get attWaiting => 'Waiting for device location…';

  @override
  String get searchLibrary => 'Search courses or materials';

  @override
  String get noMatches => 'No matching results.';

  @override
  String get appName => 'KampusOne';

  @override
  String get dashboard => 'Home';

  @override
  String get studyPlan => 'Study plan';

  @override
  String get schedule => 'Schedule';

  @override
  String get grades => 'Grades & GPA';

  @override
  String get attendance => 'Attendance';

  @override
  String get finance => 'Tuition';

  @override
  String get elearning => 'E-Learning';

  @override
  String get notifications => 'Notifications';

  @override
  String get profile => 'Profile';

  @override
  String get academic => 'Academic';

  @override
  String get assessment => 'Assessments';

  @override
  String get discussion => 'Discussion';

  @override
  String get administration => 'Digital letters';

  @override
  String get thesis => 'Thesis';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get intelligence => 'AI assistant';

  @override
  String get settings => 'Settings';

  @override
  String get more => 'More';

  @override
  String get login => 'Sign in';

  @override
  String get logout => 'Sign out';

  @override
  String get student => 'Student';

  @override
  String get lecturer => 'Lecturer';

  @override
  String get admin => 'Admin';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get demoHint => 'Choose a role to explore the app with mock data.';

  @override
  String get loginPending =>
      'Email and password sign-in arrives in the authentication stage.';

  @override
  String get configMissing =>
      'Supabase configuration is missing. Run with config.json.';

  @override
  String get unauthorized => 'You do not have access to this page.';

  @override
  String get backHome => 'Back to home';

  @override
  String get comingSoon =>
      'Not available yet. This page is still in development.';

  @override
  String get notConnectedTitle => 'Not connected yet';

  @override
  String get notConnected => 'This feature is not connected to the server yet.';

  @override
  String get loadFailed => 'The data could not be loaded.';

  @override
  String get actionFailed => 'The action failed. Try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get collapse => 'Collapse or expand menu';

  @override
  String get tagline => 'One account for every academic service';

  @override
  String get hello => 'Hello';

  @override
  String get gpaTitle => 'Cumulative grade point average';

  @override
  String get active => 'Active';

  @override
  String get creditProgress => 'Credit progress';

  @override
  String get credits => 'credits';

  @override
  String get pay => 'Pay';

  @override
  String get materials => 'Course materials';

  @override
  String get today => 'Today\'s classes';

  @override
  String get seeAll => 'See all';

  @override
  String get ongoing => 'In progress';

  @override
  String get scanQr => 'Scan attendance QR';

  @override
  String get latest => 'Latest material';

  @override
  String get room => 'Room';

  @override
  String billDue(int days) {
    return 'Tuition is due in $days days';
  }

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get emailInvalid => 'Enter a valid email.';

  @override
  String get passwordRequired => 'Password is required.';

  @override
  String get loginFailed => 'Incorrect email or password.';

  @override
  String get demoAccounts => 'Fill in a demo account';

  @override
  String get authUnavailable =>
      'The backend is not configured. Run with config.json or demo mode.';

  @override
  String get loginAccountUnavailable =>
      'This account is inactive or has not been set up by an admin.';

  @override
  String get loginRateLimited =>
      'Too many sign-in attempts. Try again in a moment.';

  @override
  String get loginNetworkError =>
      'Cannot reach the server. Check your connection and try again.';

  @override
  String get loginUnexpectedError =>
      'Something went wrong while signing in. Try again.';

  @override
  String get ips => 'Term GPA';

  @override
  String get ipk => 'GPA';

  @override
  String get totalCredits => 'Credits passed';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get noClass => 'No classes.';

  @override
  String get next => 'Upcoming';

  @override
  String get done => 'Finished';

  @override
  String get scheduled => 'Scheduled';

  @override
  String get khs => 'Study results';

  @override
  String get services => 'Academic services';

  @override
  String get lastGrades => 'Latest term grades';

  @override
  String get trend => 'Term GPA trend';

  @override
  String get search => 'Search courses';

  @override
  String get all => 'All';

  @override
  String get mandatory => 'Required';

  @override
  String get elective => 'Elective';

  @override
  String get add => 'Add';

  @override
  String get remove => 'Remove';

  @override
  String get seats => 'Seats';

  @override
  String get prereq => 'Prerequisite';

  @override
  String get full => 'Class is full';

  @override
  String get noPrereq => 'Prerequisite not passed';

  @override
  String get conflict => 'Schedule conflict';

  @override
  String get overLimit => 'Credit limit exceeded';

  @override
  String get autosaved => 'Draft saves automatically.';

  @override
  String get submit => 'Submit plan';

  @override
  String get submitConfirm =>
      'Submit this plan? It cannot be edited afterwards.';

  @override
  String get cancel => 'Cancel';

  @override
  String get draft => 'Draft';

  @override
  String get submitted => 'Awaiting approval';

  @override
  String get approved => 'Approved';

  @override
  String get revision => 'Revision required';

  @override
  String get rejected => 'Rejected';

  @override
  String get history => 'Plan history';

  @override
  String get classes => 'My classes';

  @override
  String get studentList => 'Students';

  @override
  String get gradeTab => 'Grades';

  @override
  String get searchStudent => 'Search students';

  @override
  String get enterScores => 'Enter scores';

  @override
  String get weights => 'Set weights';

  @override
  String get publishGrades => 'Publish grades';

  @override
  String get published => 'Published';

  @override
  String get finalScore => 'Final score';

  @override
  String get save => 'Save';

  @override
  String get notEntered => 'Incomplete';

  @override
  String get weightTotalErr => 'Weights must be positive and total 100.';

  @override
  String get scoreRangeErr => 'Score must be between 0 and 100.';

  @override
  String get incompleteErr => 'Some scores are missing.';

  @override
  String get lockedErr => 'Published grades are locked.';

  @override
  String get publishConfirm =>
      'Publish grades? Students will see them immediately.';

  @override
  String get savedOk => 'Saved.';

  @override
  String get publishedOk => 'Grades published.';

  @override
  String get teachingToday => 'Teaching today';

  @override
  String get authNetworkError =>
      'Could not reach the authentication service. Try again.';

  @override
  String get authProfileInvalid =>
      'Academic profile is unavailable or the account is inactive.';

  @override
  String get authLocalConfigRequired =>
      'Local Supabase configuration is invalid. Check the URL and public key.';

  @override
  String get accountCohort => 'Entry year';

  @override
  String get accountCreate => 'Create account';

  @override
  String get accountDuplicate => 'Email or academic identifier already exists.';

  @override
  String get accountEdit => 'Edit account';

  @override
  String get accountInitialPassword =>
      'Initial password (at least 12 characters)';

  @override
  String get accountName => 'Full name';

  @override
  String get accountProgram => 'Study program';

  @override
  String get accountRefresh => 'Refresh';

  @override
  String get accountSave => 'Save';

  @override
  String get accountDisabled => 'Inactive';

  @override
  String get accountEnabled => 'Active';

  @override
  String get noAcademicRecords => 'No academic records yet.';

  @override
  String academicField(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'academic_year_id': 'Academic year',
      'academic_years': 'Academic years',
      'active': 'Active',
      'capacity': 'Capacity',
      'class_id': 'Class',
      'class_lecturers': 'Lecturer assignments',
      'class_schedules': 'Schedules',
      'code': 'Code',
      'course_classes': 'Classes',
      'course_id': 'Course',
      'course_prerequisites': 'Prerequisites',
      'courses': 'Courses',
      'credits': 'Credits',
      'curricula': 'Curricula',
      'curriculum_courses': 'Curriculum courses',
      'curriculum_id': 'Curriculum',
      'ends_at': 'End time',
      'ends_on': 'End date',
      'faculties': 'Faculties',
      'faculty_id': 'Faculty',
      'label': 'Label',
      'lecturer_id': 'Lecturer',
      'name': 'Name',
      'prerequisite_id': 'Prerequisite',
      'program_id': 'Study program',
      'required': 'Required',
      'room_id': 'Room',
      'rooms': 'Rooms',
      'section': 'Section',
      'semester_id': 'Semester',
      'semesters': 'Semesters',
      'starts_at': 'Start time',
      'starts_on': 'Start date',
      'study_programs': 'Study programs',
      'weekday': 'Day (Monday 1 – Sunday 7)',
      'other': '$field',
    });
    return '$_temp0';
  }

  @override
  String get loginAcademicIdentityMissing =>
      'The academic identity for this account is incomplete. Contact an administrator.';

  @override
  String get loginInvalidRole =>
      'The account role is unsupported. Contact an administrator.';
}
