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

  /// No description provided for @searchLibrary.
  ///
  /// In id, this message translates to:
  /// **'Cari mata kuliah atau materi'**
  String get searchLibrary;

  /// No description provided for @noMatches.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada hasil yang cocok.'**
  String get noMatches;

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

  /// No description provided for @ips.
  ///
  /// In id, this message translates to:
  /// **'IPS'**
  String get ips;

  /// No description provided for @ipk.
  ///
  /// In id, this message translates to:
  /// **'IPK'**
  String get ipk;

  /// No description provided for @totalCredits.
  ///
  /// In id, this message translates to:
  /// **'SKS Lulus'**
  String get totalCredits;

  /// No description provided for @daily.
  ///
  /// In id, this message translates to:
  /// **'Harian'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In id, this message translates to:
  /// **'Mingguan'**
  String get weekly;

  /// No description provided for @noClass.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kuliah.'**
  String get noClass;

  /// No description provided for @next.
  ///
  /// In id, this message translates to:
  /// **'Berikutnya'**
  String get next;

  /// No description provided for @done.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get done;

  /// No description provided for @scheduled.
  ///
  /// In id, this message translates to:
  /// **'Terjadwal'**
  String get scheduled;

  /// No description provided for @khs.
  ///
  /// In id, this message translates to:
  /// **'Kartu Hasil Studi'**
  String get khs;

  /// No description provided for @services.
  ///
  /// In id, this message translates to:
  /// **'Layanan Akademik'**
  String get services;

  /// No description provided for @lastGrades.
  ///
  /// In id, this message translates to:
  /// **'Nilai Semester Terakhir'**
  String get lastGrades;

  /// No description provided for @trend.
  ///
  /// In id, this message translates to:
  /// **'Perkembangan IPS'**
  String get trend;

  /// No description provided for @search.
  ///
  /// In id, this message translates to:
  /// **'Cari mata kuliah'**
  String get search;

  /// No description provided for @all.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get all;

  /// No description provided for @mandatory.
  ///
  /// In id, this message translates to:
  /// **'Wajib'**
  String get mandatory;

  /// No description provided for @elective.
  ///
  /// In id, this message translates to:
  /// **'Pilihan'**
  String get elective;

  /// No description provided for @add.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get add;

  /// No description provided for @remove.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get remove;

  /// No description provided for @seats.
  ///
  /// In id, this message translates to:
  /// **'Kuota'**
  String get seats;

  /// No description provided for @prereq.
  ///
  /// In id, this message translates to:
  /// **'Prasyarat'**
  String get prereq;

  /// No description provided for @full.
  ///
  /// In id, this message translates to:
  /// **'Kelas penuh'**
  String get full;

  /// No description provided for @noPrereq.
  ///
  /// In id, this message translates to:
  /// **'Prasyarat belum lulus'**
  String get noPrereq;

  /// No description provided for @conflict.
  ///
  /// In id, this message translates to:
  /// **'Jadwal bentrok'**
  String get conflict;

  /// No description provided for @overLimit.
  ///
  /// In id, this message translates to:
  /// **'Melebihi batas SKS'**
  String get overLimit;

  /// No description provided for @autosaved.
  ///
  /// In id, this message translates to:
  /// **'Draft tersimpan otomatis.'**
  String get autosaved;

  /// No description provided for @submit.
  ///
  /// In id, this message translates to:
  /// **'Ajukan KRS'**
  String get submit;

  /// No description provided for @submitConfirm.
  ///
  /// In id, this message translates to:
  /// **'Ajukan KRS? Setelah diajukan tidak bisa diubah.'**
  String get submitConfirm;

  /// No description provided for @cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancel;

  /// No description provided for @draft.
  ///
  /// In id, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @submitted.
  ///
  /// In id, this message translates to:
  /// **'Menunggu persetujuan'**
  String get submitted;

  /// No description provided for @approved.
  ///
  /// In id, this message translates to:
  /// **'Disetujui'**
  String get approved;

  /// No description provided for @revision.
  ///
  /// In id, this message translates to:
  /// **'Perlu revisi'**
  String get revision;

  /// No description provided for @rejected.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get rejected;

  /// No description provided for @history.
  ///
  /// In id, this message translates to:
  /// **'Riwayat KRS'**
  String get history;

  /// No description provided for @classes.
  ///
  /// In id, this message translates to:
  /// **'Kelas Saya'**
  String get classes;

  /// No description provided for @studentList.
  ///
  /// In id, this message translates to:
  /// **'Mahasiswa'**
  String get studentList;

  /// No description provided for @gradeTab.
  ///
  /// In id, this message translates to:
  /// **'Nilai'**
  String get gradeTab;

  /// No description provided for @searchStudent.
  ///
  /// In id, this message translates to:
  /// **'Cari mahasiswa'**
  String get searchStudent;

  /// No description provided for @enterScores.
  ///
  /// In id, this message translates to:
  /// **'Input nilai'**
  String get enterScores;

  /// No description provided for @weights.
  ///
  /// In id, this message translates to:
  /// **'Atur bobot'**
  String get weights;

  /// No description provided for @publishGrades.
  ///
  /// In id, this message translates to:
  /// **'Publikasikan nilai'**
  String get publishGrades;

  /// No description provided for @published.
  ///
  /// In id, this message translates to:
  /// **'Dipublikasikan'**
  String get published;

  /// No description provided for @finalScore.
  ///
  /// In id, this message translates to:
  /// **'Nilai akhir'**
  String get finalScore;

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @notEntered.
  ///
  /// In id, this message translates to:
  /// **'Belum lengkap'**
  String get notEntered;

  /// No description provided for @weightTotalErr.
  ///
  /// In id, this message translates to:
  /// **'Bobot harus bilangan positif dan totalnya 100.'**
  String get weightTotalErr;

  /// No description provided for @scoreRangeErr.
  ///
  /// In id, this message translates to:
  /// **'Nilai harus 0 sampai 100.'**
  String get scoreRangeErr;

  /// No description provided for @incompleteErr.
  ///
  /// In id, this message translates to:
  /// **'Masih ada nilai yang kosong.'**
  String get incompleteErr;

  /// No description provided for @lockedErr.
  ///
  /// In id, this message translates to:
  /// **'Nilai sudah dipublikasikan dan dikunci.'**
  String get lockedErr;

  /// No description provided for @publishConfirm.
  ///
  /// In id, this message translates to:
  /// **'Publikasikan nilai? Mahasiswa langsung bisa melihatnya.'**
  String get publishConfirm;

  /// No description provided for @savedOk.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan.'**
  String get savedOk;

  /// No description provided for @publishedOk.
  ///
  /// In id, this message translates to:
  /// **'Nilai dipublikasikan.'**
  String get publishedOk;

  /// No description provided for @teachingToday.
  ///
  /// In id, this message translates to:
  /// **'Mengajar Hari Ini'**
  String get teachingToday;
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
