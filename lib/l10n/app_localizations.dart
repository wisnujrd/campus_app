import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'KampusOne'**
  String get appName;

  /// No description provided for @dashboard.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get dashboard;

  /// No description provided for @studyPlan.
  ///
  /// In id, this message translates to:
  /// **'KRS'**
  String get studyPlan;

  /// No description provided for @schedule.
  ///
  /// In id, this message translates to:
  /// **'Jadwal'**
  String get schedule;

  /// No description provided for @grades.
  ///
  /// In id, this message translates to:
  /// **'Nilai & IPK'**
  String get grades;

  /// No description provided for @attendance.
  ///
  /// In id, this message translates to:
  /// **'Presensi'**
  String get attendance;

  /// No description provided for @finance.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran UKT'**
  String get finance;

  /// No description provided for @elearning.
  ///
  /// In id, this message translates to:
  /// **'E-Learning'**
  String get elearning;

  /// No description provided for @notifications.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get notifications;

  /// No description provided for @profile.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @academic.
  ///
  /// In id, this message translates to:
  /// **'Akademik'**
  String get academic;

  /// No description provided for @assessment.
  ///
  /// In id, this message translates to:
  /// **'Tugas dan kuis'**
  String get assessment;

  /// No description provided for @discussion.
  ///
  /// In id, this message translates to:
  /// **'Diskusi'**
  String get discussion;

  /// No description provided for @administration.
  ///
  /// In id, this message translates to:
  /// **'Surat Digital'**
  String get administration;

  /// No description provided for @thesis.
  ///
  /// In id, this message translates to:
  /// **'Skripsi'**
  String get thesis;

  /// No description provided for @portfolio.
  ///
  /// In id, this message translates to:
  /// **'Portofolio'**
  String get portfolio;

  /// No description provided for @intelligence.
  ///
  /// In id, this message translates to:
  /// **'Asisten AI'**
  String get intelligence;

  /// No description provided for @settings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settings;

  /// No description provided for @more.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get more;

  /// No description provided for @login.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In id, this message translates to:
  /// **'Keluar Akun'**
  String get logout;

  /// No description provided for @student.
  ///
  /// In id, this message translates to:
  /// **'Mahasiswa'**
  String get student;

  /// No description provided for @lecturer.
  ///
  /// In id, this message translates to:
  /// **'Dosen'**
  String get lecturer;

  /// No description provided for @admin.
  ///
  /// In id, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @demoMode.
  ///
  /// In id, this message translates to:
  /// **'Mode demo'**
  String get demoMode;

  /// No description provided for @demoHint.
  ///
  /// In id, this message translates to:
  /// **'Pilih peran untuk melihat aplikasi dengan data tiruan.'**
  String get demoHint;

  /// No description provided for @loginPending.
  ///
  /// In id, this message translates to:
  /// **'Login email dan password tersedia pada tahap autentikasi.'**
  String get loginPending;

  /// No description provided for @configMissing.
  ///
  /// In id, this message translates to:
  /// **'Konfigurasi Supabase belum dimuat. Jalankan dengan config.json.'**
  String get configMissing;

  /// No description provided for @unauthorized.
  ///
  /// In id, this message translates to:
  /// **'Anda tidak memiliki akses ke halaman ini.'**
  String get unauthorized;

  /// No description provided for @backHome.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke beranda'**
  String get backHome;

  /// No description provided for @comingSoon.
  ///
  /// In id, this message translates to:
  /// **'Belum tersedia. Halaman ini masih dalam pengembangan.'**
  String get comingSoon;

  /// No description provided for @language.
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @system.
  ///
  /// In id, this message translates to:
  /// **'Ikuti sistem'**
  String get system;

  /// No description provided for @light.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get dark;

  /// No description provided for @collapse.
  ///
  /// In id, this message translates to:
  /// **'Perkecil atau perluas menu'**
  String get collapse;

  /// No description provided for @tagline.
  ///
  /// In id, this message translates to:
  /// **'Satu Akun untuk Semua Layanan Akademik'**
  String get tagline;

  /// No description provided for @hello.
  ///
  /// In id, this message translates to:
  /// **'Halo'**
  String get hello;

  /// No description provided for @gpaTitle.
  ///
  /// In id, this message translates to:
  /// **'Indeks Prestasi Kumulatif'**
  String get gpaTitle;

  /// No description provided for @active.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get active;

  /// No description provided for @creditProgress.
  ///
  /// In id, this message translates to:
  /// **'Progres Kredit Tempuh'**
  String get creditProgress;

  /// No description provided for @credits.
  ///
  /// In id, this message translates to:
  /// **'SKS'**
  String get credits;

  /// No description provided for @pay.
  ///
  /// In id, this message translates to:
  /// **'Bayar'**
  String get pay;

  /// No description provided for @materials.
  ///
  /// In id, this message translates to:
  /// **'Materi Kuliah'**
  String get materials;

  /// No description provided for @today.
  ///
  /// In id, this message translates to:
  /// **'Jadwal Hari Ini'**
  String get today;

  /// No description provided for @seeAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat Semua'**
  String get seeAll;

  /// No description provided for @ongoing.
  ///
  /// In id, this message translates to:
  /// **'Sedang Berlangsung'**
  String get ongoing;

  /// No description provided for @scanQr.
  ///
  /// In id, this message translates to:
  /// **'Scan Presensi QR'**
  String get scanQr;

  /// No description provided for @latest.
  ///
  /// In id, this message translates to:
  /// **'Materi Terbaru'**
  String get latest;

  /// No description provided for @room.
  ///
  /// In id, this message translates to:
  /// **'Ruang'**
  String get room;

  /// No description provided for @billDue.
  ///
  /// In id, this message translates to:
  /// **'Tagihan UKT jatuh tempo dalam {days} hari'**
  String billDue(int days);

  /// No description provided for @email.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In id, this message translates to:
  /// **'Kata Sandi'**
  String get password;

  /// No description provided for @emailInvalid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email yang valid.'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi wajib diisi.'**
  String get passwordRequired;

  /// No description provided for @loginFailed.
  ///
  /// In id, this message translates to:
  /// **'Email atau kata sandi salah.'**
  String get loginFailed;

  /// No description provided for @demoAccounts.
  ///
  /// In id, this message translates to:
  /// **'Isi dengan akun demo'**
  String get demoAccounts;

  /// No description provided for @authUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Autentikasi Supabase belum diintegrasikan. Gunakan mode demo.'**
  String get authUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
