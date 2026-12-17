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

  /// No description provided for @learnLockedAssignment.
  ///
  /// In id, this message translates to:
  /// **'Tugas sudah memiliki pengumpulan. Instruksi, lampiran, nilai maksimum, dan publikasi terkunci. Tenggat masih dapat diperpanjang.'**
  String get learnLockedAssignment;

  /// No description provided for @learnFileLimit.
  ///
  /// In id, this message translates to:
  /// **'Pilih PDF, gambar PNG/JPG, TXT, ZIP, atau dokumen Office modern hingga 10 MiB.'**
  String get learnFileLimit;

  /// No description provided for @learnInvalidFields.
  ///
  /// In id, this message translates to:
  /// **'Periksa judul, isi, lampiran, tautan, tenggat, dan nilai maksimum.'**
  String get learnInvalidFields;

  /// No description provided for @learnFileFailed.
  ///
  /// In id, this message translates to:
  /// **'Lampiran belum tersedia. Periksa koneksi atau coba pilih ulang.'**
  String get learnFileFailed;

  /// No description provided for @learnBackendError.
  ///
  /// In id, this message translates to:
  /// **'Data E-Learning belum dapat dimuat atau disimpan. Coba lagi.'**
  String get learnBackendError;

  /// No description provided for @learnGeneral.
  ///
  /// In id, this message translates to:
  /// **'Materi umum kelas'**
  String get learnGeneral;

  /// No description provided for @learnSaving.
  ///
  /// In id, this message translates to:
  /// **'Sedang menyimpan?'**
  String get learnSaving;

  /// No description provided for @learnNoClasses.
  ///
  /// In id, this message translates to:
  /// **'Kelas E-Learning tersedia setelah penugasan dosen atau enrollment resmi.'**
  String get learnNoClasses;

  /// No description provided for @learnToGrade.
  ///
  /// In id, this message translates to:
  /// **'Perlu dinilai'**
  String get learnToGrade;

  /// No description provided for @learnWithdraw.
  ///
  /// In id, this message translates to:
  /// **'Tarik publikasi'**
  String get learnWithdraw;

  /// No description provided for @learnWithdrawHint.
  ///
  /// In id, this message translates to:
  /// **'Item akan tersembunyi bagi mahasiswa. Data dan histori tetap tersimpan.'**
  String get learnWithdrawHint;

  /// No description provided for @learnPlan.
  ///
  /// In id, this message translates to:
  /// **'Rencana pembelajaran'**
  String get learnPlan;

  /// No description provided for @plannerSearch.
  ///
  /// In id, this message translates to:
  /// **'Cari kelas'**
  String get plannerSearch;

  /// No description provided for @attNotPresent.
  ///
  /// In id, this message translates to:
  /// **'Belum hadir'**
  String get attNotPresent;

  /// No description provided for @plannerKrsReady.
  ///
  /// In id, this message translates to:
  /// **'Pengampu diterima ? cek syarat KRS'**
  String get plannerKrsReady;

  /// No description provided for @plannerKrsWaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu pengampu untuk KRS'**
  String get plannerKrsWaiting;

  /// No description provided for @plannerClass.
  ///
  /// In id, this message translates to:
  /// **'Informasi kelas'**
  String get plannerClass;

  /// No description provided for @plannerCreate.
  ///
  /// In id, this message translates to:
  /// **'Buat kelas'**
  String get plannerCreate;

  /// No description provided for @plannerReview.
  ///
  /// In id, this message translates to:
  /// **'Tinjau dan simpan'**
  String get plannerReview;

  /// No description provided for @plannerRequired.
  ///
  /// In id, this message translates to:
  /// **'Wajib diisi'**
  String get plannerRequired;

  /// No description provided for @plannerContinue.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get plannerContinue;

  /// No description provided for @plannerSemesterError.
  ///
  /// In id, this message translates to:
  /// **'Tanggal pertemuan berada di luar semester.'**
  String get plannerSemesterError;

  /// No description provided for @plannerDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Kode kelas sudah digunakan untuk mata kuliah dan semester ini.'**
  String get plannerDuplicate;

  /// No description provided for @plannerAfterSave.
  ///
  /// In id, this message translates to:
  /// **'Setelah kelas disimpan, ajukan penugasan dosen.'**
  String get plannerAfterSave;

  /// No description provided for @attUnplanned.
  ///
  /// In id, this message translates to:
  /// **'Jadwal pertemuan belum ditetapkan admin.'**
  String get attUnplanned;

  /// No description provided for @attFutureMeeting.
  ///
  /// In id, this message translates to:
  /// **'Presensi belum dapat dibuka untuk pertemuan mendatang.'**
  String get attFutureMeeting;

  /// No description provided for @attReopen.
  ///
  /// In id, this message translates to:
  /// **'Buka kembali presensi'**
  String get attReopen;

  /// No description provided for @assignmentTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengajuan kelas mengajar'**
  String get assignmentTitle;

  /// No description provided for @assignmentPending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu konfirmasi dosen'**
  String get assignmentPending;

  /// No description provided for @assignmentAccepted.
  ///
  /// In id, this message translates to:
  /// **'Diterima'**
  String get assignmentAccepted;

  /// No description provided for @assignmentRejected.
  ///
  /// In id, this message translates to:
  /// **'Penolakan diajukan'**
  String get assignmentRejected;

  /// No description provided for @assignmentApproved.
  ///
  /// In id, this message translates to:
  /// **'Penolakan disetujui'**
  String get assignmentApproved;

  /// No description provided for @assignmentReconsider.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi ulang'**
  String get assignmentReconsider;

  /// No description provided for @assignmentUnassigned.
  ///
  /// In id, this message translates to:
  /// **'Belum ditugaskan'**
  String get assignmentUnassigned;

  /// No description provided for @assignmentReason.
  ///
  /// In id, this message translates to:
  /// **'Alasan atau catatan'**
  String get assignmentReason;

  /// No description provided for @assignmentConflict.
  ///
  /// In id, this message translates to:
  /// **'Jadwal bentrok dengan pertemuan lain.'**
  String get assignmentConflict;

  /// No description provided for @assignmentAccept.
  ///
  /// In id, this message translates to:
  /// **'Terima kelas'**
  String get assignmentAccept;

  /// No description provided for @assignmentReject.
  ///
  /// In id, this message translates to:
  /// **'Ajukan penolakan'**
  String get assignmentReject;

  /// No description provided for @assignmentApprove.
  ///
  /// In id, this message translates to:
  /// **'Setujui penolakan'**
  String get assignmentApprove;

  /// No description provided for @assignmentReturn.
  ///
  /// In id, this message translates to:
  /// **'Minta konfirmasi ulang'**
  String get assignmentReturn;

  /// No description provided for @meetingPreview.
  ///
  /// In id, this message translates to:
  /// **'Pratinjau pertemuan'**
  String get meetingPreview;

  /// No description provided for @meetingCount.
  ///
  /// In id, this message translates to:
  /// **'Jumlah pertemuan'**
  String get meetingCount;

  /// No description provided for @meetingTopic.
  ///
  /// In id, this message translates to:
  /// **'Topik pembelajaran'**
  String get meetingTopic;

  /// No description provided for @meetingDescription.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi pembelajaran'**
  String get meetingDescription;

  /// No description provided for @meetingInvalid.
  ///
  /// In id, this message translates to:
  /// **'Periksa tanggal, hari (1?7), jam, dan jumlah pertemuan (1?52).'**
  String get meetingInvalid;

  /// No description provided for @adminStatus.
  ///
  /// In id, this message translates to:
  /// **'Status'**
  String get adminStatus;

  /// No description provided for @adminUsers.
  ///
  /// In id, this message translates to:
  /// **'Pengguna akademik'**
  String get adminUsers;

  /// No description provided for @adminMaster.
  ///
  /// In id, this message translates to:
  /// **'Data master'**
  String get adminMaster;

  /// No description provided for @adminMonitor.
  ///
  /// In id, this message translates to:
  /// **'Monitoring kelas'**
  String get adminMonitor;

  /// No description provided for @adminAnnouncements.
  ///
  /// In id, this message translates to:
  /// **'Pengumuman admin'**
  String get adminAnnouncements;

  /// No description provided for @adminActivity.
  ///
  /// In id, this message translates to:
  /// **'Aktivitas administratif'**
  String get adminActivity;

  /// No description provided for @adminError.
  ///
  /// In id, this message translates to:
  /// **'Periksa isian, relasi, duplikasi atau izin.'**
  String get adminError;

  /// No description provided for @adminName.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get adminName;

  /// No description provided for @adminId.
  ///
  /// In id, this message translates to:
  /// **'Identitas'**
  String get adminId;

  /// No description provided for @adminParent.
  ///
  /// In id, this message translates to:
  /// **'ID induk'**
  String get adminParent;

  /// No description provided for @adminFaculty.
  ///
  /// In id, this message translates to:
  /// **'Fakultas'**
  String get adminFaculty;

  /// No description provided for @adminYear.
  ///
  /// In id, this message translates to:
  /// **'Tahun akademik'**
  String get adminYear;

  /// No description provided for @adminCurriculum.
  ///
  /// In id, this message translates to:
  /// **'Kurikulum'**
  String get adminCurriculum;

  /// No description provided for @adminCourse.
  ///
  /// In id, this message translates to:
  /// **'Mata kuliah'**
  String get adminCourse;

  /// No description provided for @adminSection.
  ///
  /// In id, this message translates to:
  /// **'Kode kelas'**
  String get adminSection;

  /// No description provided for @adminCapacity.
  ///
  /// In id, this message translates to:
  /// **'Kapasitas'**
  String get adminCapacity;

  /// No description provided for @adminPrereq.
  ///
  /// In id, this message translates to:
  /// **'Prasyarat'**
  String get adminPrereq;

  /// No description provided for @adminStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai (HH:mm)'**
  String get adminStart;

  /// No description provided for @adminEnd.
  ///
  /// In id, this message translates to:
  /// **'Selesai (HH:mm)'**
  String get adminEnd;

  /// No description provided for @adminDay.
  ///
  /// In id, this message translates to:
  /// **'Hari (1–5)'**
  String get adminDay;

  /// No description provided for @adminDisable.
  ///
  /// In id, this message translates to:
  /// **'Nonaktifkan'**
  String get adminDisable;

  /// No description provided for @adminEnable.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan'**
  String get adminEnable;

  /// No description provided for @adminInactive.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif'**
  String get adminInactive;

  /// No description provided for @adminAmount.
  ///
  /// In id, this message translates to:
  /// **'Nominal rupiah'**
  String get adminAmount;

  /// No description provided for @adminConfirm.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi tindakan administratif'**
  String get adminConfirm;

  /// No description provided for @adminValidation.
  ///
  /// In id, this message translates to:
  /// **'Validasi ulang saat persetujuan'**
  String get adminValidation;

  /// No description provided for @adminFilter.
  ///
  /// In id, this message translates to:
  /// **'Cari nama, kode atau status'**
  String get adminFilter;

  /// No description provided for @adminPaidSummary.
  ///
  /// In id, this message translates to:
  /// **'Total tagihan lunas'**
  String get adminPaidSummary;

  /// No description provided for @adminTarget.
  ///
  /// In id, this message translates to:
  /// **'Penerima'**
  String get adminTarget;

  /// No description provided for @adminActiveSemester.
  ///
  /// In id, this message translates to:
  /// **'Semester aktif'**
  String get adminActiveSemester;

  /// No description provided for @adminEnrollment.
  ///
  /// In id, this message translates to:
  /// **'Peserta'**
  String get adminEnrollment;

  /// No description provided for @adminRecords.
  ///
  /// In id, this message translates to:
  /// **'Catatan presensi'**
  String get adminRecords;

  /// No description provided for @profileCohort.
  ///
  /// In id, this message translates to:
  /// **'Angkatan'**
  String get profileCohort;

  /// No description provided for @profileProgram.
  ///
  /// In id, this message translates to:
  /// **'Program studi'**
  String get profileProgram;

  /// No description provided for @profileTerm.
  ///
  /// In id, this message translates to:
  /// **'Semester'**
  String get profileTerm;

  /// No description provided for @profileTeaching.
  ///
  /// In id, this message translates to:
  /// **'Kelas yang diampu'**
  String get profileTeaching;

  /// No description provided for @profileAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang KampusOne'**
  String get profileAbout;

  /// No description provided for @profileReadOnly.
  ///
  /// In id, this message translates to:
  /// **'Informasi akademik dikelola oleh kampus.'**
  String get profileReadOnly;

  /// No description provided for @dashAcademic.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan akademik'**
  String get dashAcademic;

  /// No description provided for @dashLetter.
  ///
  /// In id, this message translates to:
  /// **'Pengajuan surat terakhir'**
  String get dashLetter;

  /// No description provided for @dashTasks.
  ///
  /// In id, this message translates to:
  /// **'Tugas belum dinilai'**
  String get dashTasks;

  /// No description provided for @dashSessions.
  ///
  /// In id, this message translates to:
  /// **'Sesi presensi aktif'**
  String get dashSessions;

  /// No description provided for @dashPlanMissing.
  ///
  /// In id, this message translates to:
  /// **'Belum ada KRS'**
  String get dashPlanMissing;

  /// No description provided for @scheduleDetail.
  ///
  /// In id, this message translates to:
  /// **'Detail jadwal'**
  String get scheduleDetail;

  /// No description provided for @letterActive.
  ///
  /// In id, this message translates to:
  /// **'Surat Keterangan Aktif Kuliah'**
  String get letterActive;

  /// No description provided for @letterInternship.
  ///
  /// In id, this message translates to:
  /// **'Surat Pengantar Magang'**
  String get letterInternship;

  /// No description provided for @letterScholarship.
  ///
  /// In id, this message translates to:
  /// **'Surat Rekomendasi Beasiswa'**
  String get letterScholarship;

  /// No description provided for @letterActiveHelp.
  ///
  /// In id, this message translates to:
  /// **'Untuk membuktikan status kuliah aktif'**
  String get letterActiveHelp;

  /// No description provided for @letterInternshipHelp.
  ///
  /// In id, this message translates to:
  /// **'Untuk pengantar ke tempat magang atau kerja praktik'**
  String get letterInternshipHelp;

  /// No description provided for @letterScholarshipHelp.
  ///
  /// In id, this message translates to:
  /// **'Untuk mendukung pengajuan beasiswa'**
  String get letterScholarshipHelp;

  /// No description provided for @letterPurpose.
  ///
  /// In id, this message translates to:
  /// **'Keperluan surat'**
  String get letterPurpose;

  /// No description provided for @letterExtra.
  ///
  /// In id, this message translates to:
  /// **'Instansi tujuan atau informasi pendukung'**
  String get letterExtra;

  /// No description provided for @letterSend.
  ///
  /// In id, this message translates to:
  /// **'Ajukan surat'**
  String get letterSend;

  /// No description provided for @letterHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat surat'**
  String get letterHistory;

  /// No description provided for @letterNote.
  ///
  /// In id, this message translates to:
  /// **'Catatan verifikasi'**
  String get letterNote;

  /// No description provided for @letterReview.
  ///
  /// In id, this message translates to:
  /// **'Diperiksa'**
  String get letterReview;

  /// No description provided for @letterRevision.
  ///
  /// In id, this message translates to:
  /// **'Perlu revisi'**
  String get letterRevision;

  /// No description provided for @letterApprove.
  ///
  /// In id, this message translates to:
  /// **'Disetujui'**
  String get letterApprove;

  /// No description provided for @letterReject.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get letterReject;

  /// No description provided for @letterIssued.
  ///
  /// In id, this message translates to:
  /// **'Diterbitkan'**
  String get letterIssued;

  /// No description provided for @letterCancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get letterCancelled;

  /// No description provided for @letterSubmitted.
  ///
  /// In id, this message translates to:
  /// **'Diajukan'**
  String get letterSubmitted;

  /// No description provided for @letterDocument.
  ///
  /// In id, this message translates to:
  /// **'Lihat dokumen'**
  String get letterDocument;

  /// No description provided for @letterDemo.
  ///
  /// In id, this message translates to:
  /// **'DOKUMEN SIMULASI · BUKAN SURAT RESMI'**
  String get letterDemo;

  /// No description provided for @letterError.
  ///
  /// In id, this message translates to:
  /// **'Periksa isian, izin atau status pengajuan.'**
  String get letterError;

  /// No description provided for @letterConfirm.
  ///
  /// In id, this message translates to:
  /// **'Kirim pengajuan ini?'**
  String get letterConfirm;

  /// No description provided for @letterEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pengajuan surat.'**
  String get letterEmpty;

  /// No description provided for @noticeEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada notifikasi.'**
  String get noticeEmpty;

  /// No description provided for @noticeUnread.
  ///
  /// In id, this message translates to:
  /// **'Belum dibaca'**
  String get noticeUnread;

  /// No description provided for @noticeRead.
  ///
  /// In id, this message translates to:
  /// **'Sudah dibaca'**
  String get noticeRead;

  /// No description provided for @noticeAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get noticeAll;

  /// No description provided for @noticeMarkAll.
  ///
  /// In id, this message translates to:
  /// **'Tandai semua dibaca'**
  String get noticeMarkAll;

  /// No description provided for @noticeMissing.
  ///
  /// In id, this message translates to:
  /// **'Referensi sudah tidak tersedia.'**
  String get noticeMissing;

  /// No description provided for @noticePlan.
  ///
  /// In id, this message translates to:
  /// **'KRS diajukan'**
  String get noticePlan;

  /// No description provided for @noticeSession.
  ///
  /// In id, this message translates to:
  /// **'Sesi presensi dibuka'**
  String get noticeSession;

  /// No description provided for @noticeAttendance.
  ///
  /// In id, this message translates to:
  /// **'Presensi tercatat'**
  String get noticeAttendance;

  /// No description provided for @noticePayment.
  ///
  /// In id, this message translates to:
  /// **'Status pembayaran berubah'**
  String get noticePayment;

  /// No description provided for @noticePublished.
  ///
  /// In id, this message translates to:
  /// **'Aktivitas kelas dipublikasikan'**
  String get noticePublished;

  /// No description provided for @noticeDeadline.
  ///
  /// In id, this message translates to:
  /// **'Tenggat tugas mendekat'**
  String get noticeDeadline;

  /// No description provided for @noticeFeedback.
  ///
  /// In id, this message translates to:
  /// **'Feedback tugas tersedia'**
  String get noticeFeedback;

  /// No description provided for @noticeGrades.
  ///
  /// In id, this message translates to:
  /// **'Nilai akademik dipublikasikan'**
  String get noticeGrades;

  /// No description provided for @learnMaterial.
  ///
  /// In id, this message translates to:
  /// **'Materi'**
  String get learnMaterial;

  /// No description provided for @learnTask.
  ///
  /// In id, this message translates to:
  /// **'Tugas'**
  String get learnTask;

  /// No description provided for @learnAnnouncement.
  ///
  /// In id, this message translates to:
  /// **'Pengumuman kelas'**
  String get learnAnnouncement;

  /// No description provided for @learnMeeting.
  ///
  /// In id, this message translates to:
  /// **'Pertemuan'**
  String get learnMeeting;

  /// No description provided for @learnProgress.
  ///
  /// In id, this message translates to:
  /// **'Progres belajar'**
  String get learnProgress;

  /// No description provided for @learnDeadline.
  ///
  /// In id, this message translates to:
  /// **'Tenggat'**
  String get learnDeadline;

  /// No description provided for @learnUpcoming.
  ///
  /// In id, this message translates to:
  /// **'Tugas mendekati tenggat'**
  String get learnUpcoming;

  /// No description provided for @learnTitle.
  ///
  /// In id, this message translates to:
  /// **'Judul'**
  String get learnTitle;

  /// No description provided for @learnBody.
  ///
  /// In id, this message translates to:
  /// **'Isi atau instruksi'**
  String get learnBody;

  /// No description provided for @learnAttachment.
  ///
  /// In id, this message translates to:
  /// **'Pilih lampiran'**
  String get learnAttachment;

  /// No description provided for @learnSubmit.
  ///
  /// In id, this message translates to:
  /// **'Kumpulkan tugas'**
  String get learnSubmit;

  /// No description provided for @learnReplace.
  ///
  /// In id, this message translates to:
  /// **'Ubah pengumpulan'**
  String get learnReplace;

  /// No description provided for @learnGraded.
  ///
  /// In id, this message translates to:
  /// **'Dinilai'**
  String get learnGraded;

  /// No description provided for @learnSubmitted.
  ///
  /// In id, this message translates to:
  /// **'Dikumpulkan'**
  String get learnSubmitted;

  /// No description provided for @learnMissing.
  ///
  /// In id, this message translates to:
  /// **'Belum dikumpulkan'**
  String get learnMissing;

  /// No description provided for @learnLate.
  ///
  /// In id, this message translates to:
  /// **'Tenggat lewat'**
  String get learnLate;

  /// No description provided for @learnFeedback.
  ///
  /// In id, this message translates to:
  /// **'Feedback'**
  String get learnFeedback;

  /// No description provided for @learnScore.
  ///
  /// In id, this message translates to:
  /// **'Nilai'**
  String get learnScore;

  /// No description provided for @learnMaximum.
  ///
  /// In id, this message translates to:
  /// **'Nilai maksimum'**
  String get learnMaximum;

  /// No description provided for @learnGrade.
  ///
  /// In id, this message translates to:
  /// **'Beri nilai'**
  String get learnGrade;

  /// No description provided for @learnMark.
  ///
  /// In id, this message translates to:
  /// **'Tandai sudah dipelajari'**
  String get learnMark;

  /// No description provided for @learnStudied.
  ///
  /// In id, this message translates to:
  /// **'Sudah dipelajari'**
  String get learnStudied;

  /// No description provided for @learnDraft.
  ///
  /// In id, this message translates to:
  /// **'Draf'**
  String get learnDraft;

  /// No description provided for @learnPublish.
  ///
  /// In id, this message translates to:
  /// **'Publikasikan'**
  String get learnPublish;

  /// No description provided for @learnDocument.
  ///
  /// In id, this message translates to:
  /// **'Dokumen'**
  String get learnDocument;

  /// No description provided for @learnLink.
  ///
  /// In id, this message translates to:
  /// **'Tautan'**
  String get learnLink;

  /// No description provided for @learnVideo.
  ///
  /// In id, this message translates to:
  /// **'Video eksternal'**
  String get learnVideo;

  /// No description provided for @learnText.
  ///
  /// In id, this message translates to:
  /// **'Teks'**
  String get learnText;

  /// No description provided for @learnDownload.
  ///
  /// In id, this message translates to:
  /// **'Simulasikan unduhan'**
  String get learnDownload;

  /// No description provided for @learnMockFile.
  ///
  /// In id, this message translates to:
  /// **'Mode demo · Hanya metadata file tersimpan.'**
  String get learnMockFile;

  /// No description provided for @learnError.
  ///
  /// In id, this message translates to:
  /// **'Periksa isian atau akses kelas. File demo maksimal 10 MiB.'**
  String get learnError;

  /// No description provided for @learnDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus item ini?'**
  String get learnDelete;

  /// No description provided for @learnAll.
  ///
  /// In id, this message translates to:
  /// **'Semua kelas'**
  String get learnAll;

  /// No description provided for @learnHasTasks.
  ///
  /// In id, this message translates to:
  /// **'Dengan tugas'**
  String get learnHasTasks;

  /// No description provided for @learnEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada aktivitas.'**
  String get learnEmpty;

  /// No description provided for @learnAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get learnAdd;

  /// No description provided for @learnEdit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get learnEdit;

  /// No description provided for @learnRoster.
  ///
  /// In id, this message translates to:
  /// **'Pengumpulan mahasiswa'**
  String get learnRoster;

  /// No description provided for @learnDone.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan'**
  String get learnDone;

  /// No description provided for @learnUnavailable.
  ///
  /// In id, this message translates to:
  /// **'E-Learning tersedia untuk akun demo mahasiswa dan dosen.'**
  String get learnUnavailable;

  /// No description provided for @payDemo.
  ///
  /// In id, this message translates to:
  /// **'Simulasi UKT. Gunakan kontrol demo untuk menguji status transaksi.'**
  String get payDemo;

  /// No description provided for @payEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada tagihan UKT.'**
  String get payEmpty;

  /// No description provided for @payDue.
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo'**
  String get payDue;

  /// No description provided for @payBill.
  ///
  /// In id, this message translates to:
  /// **'Detail tagihan'**
  String get payBill;

  /// No description provided for @payUnpaid.
  ///
  /// In id, this message translates to:
  /// **'Belum lunas'**
  String get payUnpaid;

  /// No description provided for @payPaid.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get payPaid;

  /// No description provided for @payVa.
  ///
  /// In id, this message translates to:
  /// **'Virtual Account simulasi'**
  String get payVa;

  /// No description provided for @payQris.
  ///
  /// In id, this message translates to:
  /// **'QRIS simulasi'**
  String get payQris;

  /// No description provided for @payConfirm.
  ///
  /// In id, this message translates to:
  /// **'Buat transaksi simulasi?'**
  String get payConfirm;

  /// No description provided for @payHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat transaksi'**
  String get payHistory;

  /// No description provided for @payReceipt.
  ///
  /// In id, this message translates to:
  /// **'Bukti pembayaran simulasi'**
  String get payReceipt;

  /// No description provided for @payCheck.
  ///
  /// In id, this message translates to:
  /// **'Periksa status'**
  String get payCheck;

  /// No description provided for @paySuccessDemo.
  ///
  /// In id, this message translates to:
  /// **'Simulasikan berhasil'**
  String get paySuccessDemo;

  /// No description provided for @payFailDemo.
  ///
  /// In id, this message translates to:
  /// **'Simulasikan gagal'**
  String get payFailDemo;

  /// No description provided for @payCancel.
  ///
  /// In id, this message translates to:
  /// **'Batalkan transaksi'**
  String get payCancel;

  /// No description provided for @payCancelConfirm.
  ///
  /// In id, this message translates to:
  /// **'Batalkan transaksi ini?'**
  String get payCancelConfirm;

  /// No description provided for @payPending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu pembayaran'**
  String get payPending;

  /// No description provided for @paySuccess.
  ///
  /// In id, this message translates to:
  /// **'Berhasil'**
  String get paySuccess;

  /// No description provided for @payFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal'**
  String get payFailed;

  /// No description provided for @payExpired.
  ///
  /// In id, this message translates to:
  /// **'Kedaluwarsa'**
  String get payExpired;

  /// No description provided for @payCancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get payCancelled;

  /// No description provided for @payVaHelp.
  ///
  /// In id, this message translates to:
  /// **'Gunakan referensi DEMO ini di kontrol simulasi. Referensi tidak dapat ditransfer.'**
  String get payVaHelp;

  /// No description provided for @payQrHelp.
  ///
  /// In id, this message translates to:
  /// **'QRIS ini berupa simulasi alur. Jalankan kontrol demo untuk menyelesaikannya.'**
  String get payQrHelp;

  /// No description provided for @payError.
  ///
  /// In id, this message translates to:
  /// **'Transaksi tidak tersedia atau statusnya sudah berubah.'**
  String get payError;

  /// No description provided for @payNoHistory.
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi.'**
  String get payNoHistory;

  /// No description provided for @payServer.
  ///
  /// In id, this message translates to:
  /// **'Tagihan dari data kampus. Pembayaran online belum terhubung ke server.'**
  String get payServer;

  /// No description provided for @attProject.
  ///
  /// In id, this message translates to:
  /// **'Mode proyektor'**
  String get attProject;

  /// No description provided for @attExitProject.
  ///
  /// In id, this message translates to:
  /// **'Keluar dari mode proyektor'**
  String get attExitProject;

  /// No description provided for @attBackend.
  ///
  /// In id, this message translates to:
  /// **'Presensi tersinkronisasi melalui Supabase.'**
  String get attBackend;

  /// No description provided for @attPolling.
  ///
  /// In id, this message translates to:
  /// **'Realtime belum tersambung. Data dimuat ulang setiap 15 detik.'**
  String get attPolling;

  /// No description provided for @attDemo.
  ///
  /// In id, this message translates to:
  /// **'Simulasi lokal · Data hanya tersedia di aplikasi ini hingga dimulai ulang. Validasi dilakukan di perangkat.'**
  String get attDemo;

  /// No description provided for @attOpen.
  ///
  /// In id, this message translates to:
  /// **'Buka sesi'**
  String get attOpen;

  /// No description provided for @attClose.
  ///
  /// In id, this message translates to:
  /// **'Tutup sesi'**
  String get attClose;

  /// No description provided for @attMeeting.
  ///
  /// In id, this message translates to:
  /// **'Pertemuan'**
  String get attMeeting;

  /// No description provided for @attMinutes.
  ///
  /// In id, this message translates to:
  /// **'Durasi (menit)'**
  String get attMinutes;

  /// No description provided for @attRadius.
  ///
  /// In id, this message translates to:
  /// **'Radius (meter)'**
  String get attRadius;

  /// No description provided for @attLat.
  ///
  /// In id, this message translates to:
  /// **'Lintang'**
  String get attLat;

  /// No description provided for @attLon.
  ///
  /// In id, this message translates to:
  /// **'Bujur'**
  String get attLon;

  /// No description provided for @attUseLocation.
  ///
  /// In id, this message translates to:
  /// **'Gunakan lokasi perangkat'**
  String get attUseLocation;

  /// No description provided for @attPoint.
  ///
  /// In id, this message translates to:
  /// **'Koordinat awal adalah contoh. Sesuaikan titik pusat untuk kelas ini.'**
  String get attPoint;

  /// No description provided for @attEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada sesi aktif.'**
  String get attEmpty;

  /// No description provided for @attHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat kehadiran'**
  String get attHistory;

  /// No description provided for @attRecap.
  ///
  /// In id, this message translates to:
  /// **'Rekap pertemuan'**
  String get attRecap;

  /// No description provided for @attPresent.
  ///
  /// In id, this message translates to:
  /// **'Hadir'**
  String get attPresent;

  /// No description provided for @attNone.
  ///
  /// In id, this message translates to:
  /// **'Belum tercatat'**
  String get attNone;

  /// No description provided for @attEnded.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get attEnded;

  /// No description provided for @attSession.
  ///
  /// In id, this message translates to:
  /// **'Sisa sesi'**
  String get attSession;

  /// No description provided for @attCode.
  ///
  /// In id, this message translates to:
  /// **'QR berganti dalam'**
  String get attCode;

  /// No description provided for @attInside.
  ///
  /// In id, this message translates to:
  /// **'Simulasi QR · Dalam radius'**
  String get attInside;

  /// No description provided for @attOutside.
  ///
  /// In id, this message translates to:
  /// **'Simulasi QR · Luar radius'**
  String get attOutside;

  /// No description provided for @attDevice.
  ///
  /// In id, this message translates to:
  /// **'Kamera dan lokasi perangkat'**
  String get attDevice;

  /// No description provided for @attDemoMode.
  ///
  /// In id, this message translates to:
  /// **'Simulasi'**
  String get attDemoMode;

  /// No description provided for @attDeviceMode.
  ///
  /// In id, this message translates to:
  /// **'Perangkat'**
  String get attDeviceMode;

  /// No description provided for @attScan.
  ///
  /// In id, this message translates to:
  /// **'Arahkan kamera ke QR sesi ini. Lokasi perangkat akan diperiksa setelah pemindaian.'**
  String get attScan;

  /// No description provided for @attSuccess.
  ///
  /// In id, this message translates to:
  /// **'Presensi berhasil dicatat.'**
  String get attSuccess;

  /// No description provided for @attNoHistory.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pertemuan dengan sesi presensi.'**
  String get attNoHistory;

  /// No description provided for @attForbidden.
  ///
  /// In id, this message translates to:
  /// **'Anda tidak mengampu kelas ini.'**
  String get attForbidden;

  /// No description provided for @attNotEnrolled.
  ///
  /// In id, this message translates to:
  /// **'Anda tidak terdaftar di kelas ini.'**
  String get attNotEnrolled;

  /// No description provided for @attInvalidSettings.
  ///
  /// In id, this message translates to:
  /// **'Periksa koordinat, durasi 1–1440 menit dan radius lebih dari 0 hingga 10.000 m.'**
  String get attInvalidSettings;

  /// No description provided for @attAlreadyOpen.
  ///
  /// In id, this message translates to:
  /// **'Masih ada sesi aktif di kelas ini.'**
  String get attAlreadyOpen;

  /// No description provided for @attClosed.
  ///
  /// In id, this message translates to:
  /// **'Sesi telah ditutup.'**
  String get attClosed;

  /// No description provided for @attExpired.
  ///
  /// In id, this message translates to:
  /// **'Waktu sesi telah habis.'**
  String get attExpired;

  /// No description provided for @attInvalidToken.
  ///
  /// In id, this message translates to:
  /// **'QR tidak sesuai dengan sesi ini.'**
  String get attInvalidToken;

  /// No description provided for @attExpiredToken.
  ///
  /// In id, this message translates to:
  /// **'QR kedaluwarsa. Pindai QR terbaru.'**
  String get attExpiredToken;

  /// No description provided for @attOutsideError.
  ///
  /// In id, this message translates to:
  /// **'Lokasi berada di luar radius kelas.'**
  String get attOutsideError;

  /// No description provided for @attDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Kehadiran untuk pertemuan ini sudah tercatat.'**
  String get attDuplicate;

  /// No description provided for @attDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin ditolak. Izinkan akses di pengaturan perangkat atau browser.'**
  String get attDenied;

  /// No description provided for @attUnsupported.
  ///
  /// In id, this message translates to:
  /// **'Perangkat atau browser tidak mendukung fitur ini.'**
  String get attUnsupported;

  /// No description provided for @attLocationOff.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan layanan lokasi perangkat.'**
  String get attLocationOff;

  /// No description provided for @attInaccurateLocation.
  ///
  /// In id, this message translates to:
  /// **'Akurasi lokasi terlalu rendah. Coba lagi di dekat jendela atau di luar ruangan.'**
  String get attInaccurateLocation;

  /// No description provided for @attStaleLocation.
  ///
  /// In id, this message translates to:
  /// **'Data lokasi sudah terlalu lama. Pindai QR kembali.'**
  String get attStaleLocation;

  /// No description provided for @attLocationFailed.
  ///
  /// In id, this message translates to:
  /// **'Lokasi tidak tersedia. Periksa izin, GPS atau koneksi HTTPS.'**
  String get attLocationFailed;

  /// No description provided for @attCameraFailed.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak tersedia. Periksa izin kamera dan koneksi HTTPS.'**
  String get attCameraFailed;

  /// No description provided for @attUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Presensi tidak tersedia. Gunakan mode demo dan masuk kembali.'**
  String get attUnavailable;

  /// No description provided for @attLive.
  ///
  /// In id, this message translates to:
  /// **'Sesi aktif'**
  String get attLive;

  /// No description provided for @attClass.
  ///
  /// In id, this message translates to:
  /// **'Kelas'**
  String get attClass;

  /// No description provided for @attRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get attRetry;

  /// No description provided for @attWaiting.
  ///
  /// In id, this message translates to:
  /// **'Menunggu lokasi perangkat…'**
  String get attWaiting;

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

  /// No description provided for @notConnectedTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum terhubung'**
  String get notConnectedTitle;

  /// No description provided for @notConnected.
  ///
  /// In id, this message translates to:
  /// **'Fitur ini belum terhubung ke server.'**
  String get notConnected;

  /// No description provided for @loadFailed.
  ///
  /// In id, this message translates to:
  /// **'Data tidak dapat dimuat.'**
  String get loadFailed;

  /// No description provided for @actionFailed.
  ///
  /// In id, this message translates to:
  /// **'Tindakan gagal. Coba lagi.'**
  String get actionFailed;

  /// No description provided for @refresh.
  ///
  /// In id, this message translates to:
  /// **'Muat ulang'**
  String get refresh;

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
  /// **'Backend belum dikonfigurasi. Jalankan dengan config.json atau mode demo.'**
  String get authUnavailable;

  /// No description provided for @loginAccountUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Akun tidak aktif atau belum disiapkan admin.'**
  String get loginAccountUnavailable;

  /// No description provided for @loginRateLimited.
  ///
  /// In id, this message translates to:
  /// **'Terlalu banyak percobaan masuk. Coba lagi beberapa saat lagi.'**
  String get loginRateLimited;

  /// No description provided for @loginNetworkError.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.'**
  String get loginNetworkError;

  /// No description provided for @loginUnexpectedError.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan saat masuk. Coba lagi.'**
  String get loginUnexpectedError;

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

  /// No description provided for @authNetworkError.
  ///
  /// In id, this message translates to:
  /// **'Koneksi ke layanan autentikasi gagal. Coba lagi.'**
  String get authNetworkError;

  /// No description provided for @authProfileInvalid.
  ///
  /// In id, this message translates to:
  /// **'Profil akademik tidak tersedia atau akun nonaktif.'**
  String get authProfileInvalid;

  /// No description provided for @authLocalConfigRequired.
  ///
  /// In id, this message translates to:
  /// **'Konfigurasi Supabase lokal tidak valid. Periksa URL dan key publik.'**
  String get authLocalConfigRequired;

  /// No description provided for @accountCohort.
  ///
  /// In id, this message translates to:
  /// **'Tahun masuk'**
  String get accountCohort;

  /// No description provided for @accountCreate.
  ///
  /// In id, this message translates to:
  /// **'Buat akun'**
  String get accountCreate;

  /// No description provided for @accountDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Email atau identitas akademik sudah terdaftar.'**
  String get accountDuplicate;

  /// No description provided for @accountEdit.
  ///
  /// In id, this message translates to:
  /// **'Edit akun'**
  String get accountEdit;

  /// No description provided for @accountInitialPassword.
  ///
  /// In id, this message translates to:
  /// **'Password awal (minimal 12 karakter)'**
  String get accountInitialPassword;

  /// No description provided for @accountName.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap'**
  String get accountName;

  /// No description provided for @accountProgram.
  ///
  /// In id, this message translates to:
  /// **'Program studi'**
  String get accountProgram;

  /// No description provided for @accountRefresh.
  ///
  /// In id, this message translates to:
  /// **'Muat ulang'**
  String get accountRefresh;

  /// No description provided for @accountSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get accountSave;

  /// No description provided for @accountDisabled.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif'**
  String get accountDisabled;

  /// No description provided for @accountEnabled.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get accountEnabled;

  /// No description provided for @noAcademicRecords.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data akademik.'**
  String get noAcademicRecords;

  /// No description provided for @academicField.
  ///
  /// In id, this message translates to:
  /// **'{field, select, academic_year_id {Tahun akademik} academic_years {Tahun akademik} active {Aktif} capacity {Kapasitas} class_id {Kelas} class_lecturers {Penugasan dosen} class_schedules {Jadwal} code {Kode} course_classes {Kelas} course_id {Mata kuliah} course_prerequisites {Prasyarat} courses {Mata kuliah} credits {SKS} curricula {Kurikulum} curriculum_courses {Mata kuliah kurikulum} curriculum_id {Kurikulum} ends_at {Jam selesai} ends_on {Tanggal selesai} faculties {Fakultas} faculty_id {Fakultas} label {Label} lecturer_id {Dosen} name {Nama} prerequisite_id {Prasyarat} program_id {Program studi} required {Wajib} room_id {Ruangan} rooms {Ruangan} section {Paralel} semester_id {Semester} semesters {Semester} starts_at {Jam mulai} starts_on {Tanggal mulai} study_programs {Program studi} weekday {Hari (Senin 1 – Minggu 7)} other {{field}}}'**
  String academicField(String field);

  /// No description provided for @loginAcademicIdentityMissing.
  ///
  /// In id, this message translates to:
  /// **'Identitas akademik akun belum lengkap. Hubungi admin.'**
  String get loginAcademicIdentityMissing;

  /// No description provided for @loginInvalidRole.
  ///
  /// In id, this message translates to:
  /// **'Peran akun tidak dikenali. Hubungi admin.'**
  String get loginInvalidRole;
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
