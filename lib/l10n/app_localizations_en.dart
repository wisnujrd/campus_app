// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
      'Supabase authentication is not integrated yet. Use demo mode.';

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
}
