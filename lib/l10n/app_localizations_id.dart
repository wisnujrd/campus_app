// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get learnLockedAssignment =>
      'Tugas sudah memiliki pengumpulan. Instruksi, lampiran, nilai maksimum, dan publikasi terkunci. Tenggat masih dapat diperpanjang.';

  @override
  String get learnFileLimit =>
      'Pilih PDF, gambar PNG/JPG, TXT, ZIP, atau dokumen Office modern hingga 10 MiB.';

  @override
  String get learnInvalidFields =>
      'Periksa judul, isi, lampiran, tautan, tenggat, dan nilai maksimum.';

  @override
  String get learnFileFailed =>
      'Lampiran belum tersedia. Periksa koneksi atau coba pilih ulang.';

  @override
  String get learnBackendError =>
      'Data E-Learning belum dapat dimuat atau disimpan. Coba lagi.';

  @override
  String get learnGeneral => 'Materi umum kelas';

  @override
  String get learnSaving => 'Sedang menyimpan?';

  @override
  String get learnNoClasses =>
      'Kelas E-Learning tersedia setelah penugasan dosen atau enrollment resmi.';

  @override
  String get learnToGrade => 'Perlu dinilai';

  @override
  String get learnWithdraw => 'Tarik publikasi';

  @override
  String get learnWithdrawHint =>
      'Item akan tersembunyi bagi mahasiswa. Data dan histori tetap tersimpan.';

  @override
  String get learnPlan => 'Rencana pembelajaran';

  @override
  String get plannerSearch => 'Cari kelas';

  @override
  String get attNotPresent => 'Belum hadir';

  @override
  String get plannerKrsReady => 'Pengampu diterima ? cek syarat KRS';

  @override
  String get plannerKrsWaiting => 'Menunggu pengampu untuk KRS';

  @override
  String get plannerClass => 'Informasi kelas';

  @override
  String get plannerCreate => 'Buat kelas';

  @override
  String get plannerReview => 'Tinjau dan simpan';

  @override
  String get plannerRequired => 'Wajib diisi';

  @override
  String get plannerContinue => 'Lanjut';

  @override
  String get plannerSemesterError =>
      'Tanggal pertemuan berada di luar semester.';

  @override
  String get plannerDuplicate =>
      'Kode kelas sudah digunakan untuk mata kuliah dan semester ini.';

  @override
  String get plannerAfterSave =>
      'Setelah kelas disimpan, ajukan penugasan dosen.';

  @override
  String get attUnplanned => 'Jadwal pertemuan belum ditetapkan admin.';

  @override
  String get attFutureMeeting =>
      'Presensi belum dapat dibuka untuk pertemuan mendatang.';

  @override
  String get attReopen => 'Buka kembali presensi';

  @override
  String get assignmentTitle => 'Pengajuan kelas mengajar';

  @override
  String get assignmentPending => 'Menunggu konfirmasi dosen';

  @override
  String get assignmentAccepted => 'Diterima';

  @override
  String get assignmentRejected => 'Penolakan diajukan';

  @override
  String get assignmentApproved => 'Penolakan disetujui';

  @override
  String get assignmentReconsider => 'Konfirmasi ulang';

  @override
  String get assignmentUnassigned => 'Belum ditugaskan';

  @override
  String get assignmentReason => 'Alasan atau catatan';

  @override
  String get assignmentConflict => 'Jadwal bentrok dengan pertemuan lain.';

  @override
  String get assignmentAccept => 'Terima kelas';

  @override
  String get assignmentReject => 'Ajukan penolakan';

  @override
  String get assignmentApprove => 'Setujui penolakan';

  @override
  String get assignmentReturn => 'Minta konfirmasi ulang';

  @override
  String get meetingPreview => 'Pratinjau pertemuan';

  @override
  String get meetingCount => 'Jumlah pertemuan';

  @override
  String get meetingTopic => 'Topik pembelajaran';

  @override
  String get meetingDescription => 'Deskripsi pembelajaran';

  @override
  String get meetingInvalid =>
      'Periksa tanggal, hari (1?7), jam, dan jumlah pertemuan (1?52).';

  @override
  String get adminStatus => 'Status';

  @override
  String get adminUsers => 'Pengguna akademik';

  @override
  String get adminMaster => 'Data master';

  @override
  String get adminMonitor => 'Monitoring kelas';

  @override
  String get adminAnnouncements => 'Pengumuman admin';

  @override
  String get adminActivity => 'Aktivitas administratif';

  @override
  String get adminError => 'Periksa isian, relasi, duplikasi atau izin.';

  @override
  String get adminName => 'Nama';

  @override
  String get adminId => 'Identitas';

  @override
  String get adminParent => 'ID induk';

  @override
  String get adminFaculty => 'Fakultas';

  @override
  String get adminYear => 'Tahun akademik';

  @override
  String get adminCurriculum => 'Kurikulum';

  @override
  String get adminCourse => 'Mata kuliah';

  @override
  String get adminSection => 'Kode kelas';

  @override
  String get adminCapacity => 'Kapasitas';

  @override
  String get adminPrereq => 'Prasyarat';

  @override
  String get adminStart => 'Mulai (HH:mm)';

  @override
  String get adminEnd => 'Selesai (HH:mm)';

  @override
  String get adminDay => 'Hari (1–5)';

  @override
  String get adminDisable => 'Nonaktifkan';

  @override
  String get adminEnable => 'Aktifkan';

  @override
  String get adminInactive => 'Nonaktif';

  @override
  String get adminAmount => 'Nominal rupiah';

  @override
  String get adminConfirm => 'Konfirmasi tindakan administratif';

  @override
  String get adminValidation => 'Validasi ulang saat persetujuan';

  @override
  String get adminFilter => 'Cari nama, kode atau status';

  @override
  String get adminPaidSummary => 'Total tagihan lunas';

  @override
  String get adminTarget => 'Penerima';

  @override
  String get adminActiveSemester => 'Semester aktif';

  @override
  String get adminEnrollment => 'Peserta';

  @override
  String get adminRecords => 'Catatan presensi';

  @override
  String get profileCohort => 'Angkatan';

  @override
  String get profileProgram => 'Program studi';

  @override
  String get profileTerm => 'Semester';

  @override
  String get profileTeaching => 'Kelas yang diampu';

  @override
  String get profileAbout => 'Tentang KampusOne';

  @override
  String get profileReadOnly => 'Informasi akademik dikelola oleh kampus.';

  @override
  String get dashAcademic => 'Ringkasan akademik';

  @override
  String get dashLetter => 'Pengajuan surat terakhir';

  @override
  String get dashTasks => 'Tugas belum dinilai';

  @override
  String get dashSessions => 'Sesi presensi aktif';

  @override
  String get dashPlanMissing => 'Belum ada KRS';

  @override
  String get scheduleDetail => 'Detail jadwal';

  @override
  String get letterActive => 'Surat Keterangan Aktif Kuliah';

  @override
  String get letterInternship => 'Surat Pengantar Magang';

  @override
  String get letterScholarship => 'Surat Rekomendasi Beasiswa';

  @override
  String get letterActiveHelp => 'Untuk membuktikan status kuliah aktif';

  @override
  String get letterInternshipHelp =>
      'Untuk pengantar ke tempat magang atau kerja praktik';

  @override
  String get letterScholarshipHelp => 'Untuk mendukung pengajuan beasiswa';

  @override
  String get letterPurpose => 'Keperluan surat';

  @override
  String get letterExtra => 'Instansi tujuan atau informasi pendukung';

  @override
  String get letterSend => 'Ajukan surat';

  @override
  String get letterHistory => 'Riwayat surat';

  @override
  String get letterNote => 'Catatan verifikasi';

  @override
  String get letterReview => 'Diperiksa';

  @override
  String get letterRevision => 'Perlu revisi';

  @override
  String get letterApprove => 'Disetujui';

  @override
  String get letterReject => 'Ditolak';

  @override
  String get letterIssued => 'Diterbitkan';

  @override
  String get letterCancelled => 'Dibatalkan';

  @override
  String get letterSubmitted => 'Diajukan';

  @override
  String get letterDocument => 'Lihat dokumen';

  @override
  String get letterDemo => 'DOKUMEN SIMULASI · BUKAN SURAT RESMI';

  @override
  String get letterError => 'Periksa isian, izin atau status pengajuan.';

  @override
  String get letterConfirm => 'Kirim pengajuan ini?';

  @override
  String get letterEmpty => 'Belum ada pengajuan surat.';

  @override
  String get noticeEmpty => 'Belum ada notifikasi.';

  @override
  String get noticeUnread => 'Belum dibaca';

  @override
  String get noticeRead => 'Sudah dibaca';

  @override
  String get noticeAll => 'Semua';

  @override
  String get noticeMarkAll => 'Tandai semua dibaca';

  @override
  String get noticeMissing => 'Referensi sudah tidak tersedia.';

  @override
  String get noticePlan => 'KRS diajukan';

  @override
  String get noticeSession => 'Sesi presensi dibuka';

  @override
  String get noticeAttendance => 'Presensi tercatat';

  @override
  String get noticePayment => 'Status pembayaran berubah';

  @override
  String get noticePublished => 'Aktivitas kelas dipublikasikan';

  @override
  String get noticeDeadline => 'Tenggat tugas mendekat';

  @override
  String get noticeFeedback => 'Feedback tugas tersedia';

  @override
  String get noticeGrades => 'Nilai akademik dipublikasikan';

  @override
  String get learnMaterial => 'Materi';

  @override
  String get learnTask => 'Tugas';

  @override
  String get learnAnnouncement => 'Pengumuman kelas';

  @override
  String get learnMeeting => 'Pertemuan';

  @override
  String get learnProgress => 'Progres belajar';

  @override
  String get learnDeadline => 'Tenggat';

  @override
  String get learnUpcoming => 'Tugas mendekati tenggat';

  @override
  String get learnTitle => 'Judul';

  @override
  String get learnBody => 'Isi atau instruksi';

  @override
  String get learnAttachment => 'Pilih lampiran';

  @override
  String get learnSubmit => 'Kumpulkan tugas';

  @override
  String get learnReplace => 'Ubah pengumpulan';

  @override
  String get learnGraded => 'Dinilai';

  @override
  String get learnSubmitted => 'Dikumpulkan';

  @override
  String get learnMissing => 'Belum dikumpulkan';

  @override
  String get learnLate => 'Tenggat lewat';

  @override
  String get learnFeedback => 'Feedback';

  @override
  String get learnScore => 'Nilai';

  @override
  String get learnMaximum => 'Nilai maksimum';

  @override
  String get learnGrade => 'Beri nilai';

  @override
  String get learnMark => 'Tandai sudah dipelajari';

  @override
  String get learnStudied => 'Sudah dipelajari';

  @override
  String get learnDraft => 'Draf';

  @override
  String get learnPublish => 'Publikasikan';

  @override
  String get learnDocument => 'Dokumen';

  @override
  String get learnLink => 'Tautan';

  @override
  String get learnVideo => 'Video eksternal';

  @override
  String get learnText => 'Teks';

  @override
  String get learnDownload => 'Simulasikan unduhan';

  @override
  String get learnMockFile => 'Mode demo · Hanya metadata file tersimpan.';

  @override
  String get learnError =>
      'Periksa isian atau akses kelas. File demo maksimal 10 MiB.';

  @override
  String get learnDelete => 'Hapus item ini?';

  @override
  String get learnAll => 'Semua kelas';

  @override
  String get learnHasTasks => 'Dengan tugas';

  @override
  String get learnEmpty => 'Belum ada aktivitas.';

  @override
  String get learnAdd => 'Tambah';

  @override
  String get learnEdit => 'Ubah';

  @override
  String get learnRoster => 'Pengumpulan mahasiswa';

  @override
  String get learnDone => 'Tersimpan';

  @override
  String get learnUnavailable =>
      'E-Learning tersedia untuk akun demo mahasiswa dan dosen.';

  @override
  String get payDemo =>
      'Simulasi UKT. Gunakan kontrol demo untuk menguji status transaksi.';

  @override
  String get payEmpty => 'Tidak ada tagihan UKT.';

  @override
  String get payDue => 'Jatuh tempo';

  @override
  String get payBill => 'Detail tagihan';

  @override
  String get payUnpaid => 'Belum lunas';

  @override
  String get payPaid => 'Lunas';

  @override
  String get payVa => 'Virtual Account simulasi';

  @override
  String get payQris => 'QRIS simulasi';

  @override
  String get payConfirm => 'Buat transaksi simulasi?';

  @override
  String get payHistory => 'Riwayat transaksi';

  @override
  String get payReceipt => 'Bukti pembayaran simulasi';

  @override
  String get payCheck => 'Periksa status';

  @override
  String get paySuccessDemo => 'Simulasikan berhasil';

  @override
  String get payFailDemo => 'Simulasikan gagal';

  @override
  String get payCancel => 'Batalkan transaksi';

  @override
  String get payCancelConfirm => 'Batalkan transaksi ini?';

  @override
  String get payPending => 'Menunggu pembayaran';

  @override
  String get paySuccess => 'Berhasil';

  @override
  String get payFailed => 'Gagal';

  @override
  String get payExpired => 'Kedaluwarsa';

  @override
  String get payCancelled => 'Dibatalkan';

  @override
  String get payVaHelp =>
      'Gunakan referensi DEMO ini di kontrol simulasi. Referensi tidak dapat ditransfer.';

  @override
  String get payQrHelp =>
      'QRIS ini berupa simulasi alur. Jalankan kontrol demo untuk menyelesaikannya.';

  @override
  String get payError =>
      'Transaksi tidak tersedia atau statusnya sudah berubah.';

  @override
  String get payNoHistory => 'Belum ada transaksi.';

  @override
  String get payServer =>
      'Tagihan dari data kampus. Pembayaran online belum terhubung ke server.';

  @override
  String get attProject => 'Mode proyektor';

  @override
  String get attExitProject => 'Keluar dari mode proyektor';

  @override
  String get attBackend => 'Presensi tersinkronisasi melalui Supabase.';

  @override
  String get attPolling =>
      'Realtime belum tersambung. Data dimuat ulang setiap 15 detik.';

  @override
  String get attDemo =>
      'Simulasi lokal · Data hanya tersedia di aplikasi ini hingga dimulai ulang. Validasi dilakukan di perangkat.';

  @override
  String get attOpen => 'Buka sesi';

  @override
  String get attClose => 'Tutup sesi';

  @override
  String get attMeeting => 'Pertemuan';

  @override
  String get attMinutes => 'Durasi (menit)';

  @override
  String get attRadius => 'Radius (meter)';

  @override
  String get attLat => 'Lintang';

  @override
  String get attLon => 'Bujur';

  @override
  String get attUseLocation => 'Gunakan lokasi perangkat';

  @override
  String get attPoint =>
      'Koordinat awal adalah contoh. Sesuaikan titik pusat untuk kelas ini.';

  @override
  String get attEmpty => 'Tidak ada sesi aktif.';

  @override
  String get attHistory => 'Riwayat kehadiran';

  @override
  String get attRecap => 'Rekap pertemuan';

  @override
  String get attPresent => 'Hadir';

  @override
  String get attNone => 'Belum tercatat';

  @override
  String get attEnded => 'Selesai';

  @override
  String get attSession => 'Sisa sesi';

  @override
  String get attCode => 'QR berganti dalam';

  @override
  String get attInside => 'Simulasi QR · Dalam radius';

  @override
  String get attOutside => 'Simulasi QR · Luar radius';

  @override
  String get attDevice => 'Kamera dan lokasi perangkat';

  @override
  String get attDemoMode => 'Simulasi';

  @override
  String get attDeviceMode => 'Perangkat';

  @override
  String get attScan =>
      'Arahkan kamera ke QR sesi ini. Lokasi perangkat akan diperiksa setelah pemindaian.';

  @override
  String get attSuccess => 'Presensi berhasil dicatat.';

  @override
  String get attNoHistory => 'Belum ada pertemuan dengan sesi presensi.';

  @override
  String get attForbidden => 'Anda tidak mengampu kelas ini.';

  @override
  String get attNotEnrolled => 'Anda tidak terdaftar di kelas ini.';

  @override
  String get attInvalidSettings =>
      'Periksa koordinat, durasi 1–1440 menit dan radius lebih dari 0 hingga 10.000 m.';

  @override
  String get attAlreadyOpen => 'Masih ada sesi aktif di kelas ini.';

  @override
  String get attClosed => 'Sesi telah ditutup.';

  @override
  String get attExpired => 'Waktu sesi telah habis.';

  @override
  String get attInvalidToken => 'QR tidak sesuai dengan sesi ini.';

  @override
  String get attExpiredToken => 'QR kedaluwarsa. Pindai QR terbaru.';

  @override
  String get attOutsideError => 'Lokasi berada di luar radius kelas.';

  @override
  String get attDuplicate => 'Kehadiran untuk pertemuan ini sudah tercatat.';

  @override
  String get attDenied =>
      'Izin ditolak. Izinkan akses di pengaturan perangkat atau browser.';

  @override
  String get attUnsupported =>
      'Perangkat atau browser tidak mendukung fitur ini.';

  @override
  String get attLocationOff => 'Aktifkan layanan lokasi perangkat.';

  @override
  String get attInaccurateLocation =>
      'Akurasi lokasi terlalu rendah. Coba lagi di dekat jendela atau di luar ruangan.';

  @override
  String get attStaleLocation =>
      'Data lokasi sudah terlalu lama. Pindai QR kembali.';

  @override
  String get attLocationFailed =>
      'Lokasi tidak tersedia. Periksa izin, GPS atau koneksi HTTPS.';

  @override
  String get attCameraFailed =>
      'Kamera tidak tersedia. Periksa izin kamera dan koneksi HTTPS.';

  @override
  String get attUnavailable =>
      'Presensi tidak tersedia. Gunakan mode demo dan masuk kembali.';

  @override
  String get attLive => 'Sesi aktif';

  @override
  String get attClass => 'Kelas';

  @override
  String get attRetry => 'Coba lagi';

  @override
  String get attWaiting => 'Menunggu lokasi perangkat…';

  @override
  String get searchLibrary => 'Cari mata kuliah atau materi';

  @override
  String get noMatches => 'Tidak ada hasil yang cocok.';

  @override
  String get appName => 'KampusOne';

  @override
  String get dashboard => 'Beranda';

  @override
  String get studyPlan => 'KRS';

  @override
  String get schedule => 'Jadwal';

  @override
  String get grades => 'Nilai & IPK';

  @override
  String get attendance => 'Presensi';

  @override
  String get finance => 'Pembayaran UKT';

  @override
  String get elearning => 'E-Learning';

  @override
  String get notifications => 'Notifikasi';

  @override
  String get profile => 'Profil';

  @override
  String get academic => 'Akademik';

  @override
  String get assessment => 'Tugas dan kuis';

  @override
  String get discussion => 'Diskusi';

  @override
  String get administration => 'Surat Digital';

  @override
  String get thesis => 'Skripsi';

  @override
  String get portfolio => 'Portofolio';

  @override
  String get intelligence => 'Asisten AI';

  @override
  String get settings => 'Pengaturan';

  @override
  String get more => 'Lainnya';

  @override
  String get login => 'Masuk';

  @override
  String get logout => 'Keluar Akun';

  @override
  String get student => 'Mahasiswa';

  @override
  String get lecturer => 'Dosen';

  @override
  String get admin => 'Admin';

  @override
  String get demoMode => 'Mode demo';

  @override
  String get demoHint =>
      'Pilih peran untuk melihat aplikasi dengan data tiruan.';

  @override
  String get loginPending =>
      'Login email dan password tersedia pada tahap autentikasi.';

  @override
  String get configMissing =>
      'Konfigurasi Supabase belum dimuat. Jalankan dengan config.json.';

  @override
  String get unauthorized => 'Anda tidak memiliki akses ke halaman ini.';

  @override
  String get backHome => 'Kembali ke beranda';

  @override
  String get comingSoon =>
      'Belum tersedia. Halaman ini masih dalam pengembangan.';

  @override
  String get notConnectedTitle => 'Belum terhubung';

  @override
  String get notConnected => 'Fitur ini belum terhubung ke server.';

  @override
  String get loadFailed => 'Data tidak dapat dimuat.';

  @override
  String get actionFailed => 'Tindakan gagal. Coba lagi.';

  @override
  String get refresh => 'Muat ulang';

  @override
  String get language => 'Bahasa';

  @override
  String get theme => 'Tema';

  @override
  String get system => 'Ikuti sistem';

  @override
  String get light => 'Terang';

  @override
  String get dark => 'Gelap';

  @override
  String get collapse => 'Perkecil atau perluas menu';

  @override
  String get tagline => 'Satu Akun untuk Semua Layanan Akademik';

  @override
  String get hello => 'Halo';

  @override
  String get gpaTitle => 'Indeks Prestasi Kumulatif';

  @override
  String get active => 'Aktif';

  @override
  String get creditProgress => 'Progres Kredit Tempuh';

  @override
  String get credits => 'SKS';

  @override
  String get pay => 'Bayar';

  @override
  String get materials => 'Materi Kuliah';

  @override
  String get today => 'Jadwal Hari Ini';

  @override
  String get seeAll => 'Lihat Semua';

  @override
  String get ongoing => 'Sedang Berlangsung';

  @override
  String get scanQr => 'Scan Presensi QR';

  @override
  String get latest => 'Materi Terbaru';

  @override
  String get room => 'Ruang';

  @override
  String billDue(int days) {
    return 'Tagihan UKT jatuh tempo dalam $days hari';
  }

  @override
  String get email => 'Email';

  @override
  String get password => 'Kata Sandi';

  @override
  String get emailInvalid => 'Masukkan email yang valid.';

  @override
  String get passwordRequired => 'Kata sandi wajib diisi.';

  @override
  String get loginFailed => 'Email atau kata sandi salah.';

  @override
  String get demoAccounts => 'Isi dengan akun demo';

  @override
  String get authUnavailable =>
      'Backend belum dikonfigurasi. Jalankan dengan config.json atau mode demo.';

  @override
  String get loginAccountUnavailable =>
      'Akun tidak aktif atau belum disiapkan admin.';

  @override
  String get loginRateLimited =>
      'Terlalu banyak percobaan masuk. Coba lagi beberapa saat lagi.';

  @override
  String get loginNetworkError =>
      'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.';

  @override
  String get loginUnexpectedError => 'Terjadi kesalahan saat masuk. Coba lagi.';

  @override
  String get ips => 'IPS';

  @override
  String get ipk => 'IPK';

  @override
  String get totalCredits => 'SKS Lulus';

  @override
  String get daily => 'Harian';

  @override
  String get weekly => 'Mingguan';

  @override
  String get noClass => 'Tidak ada kuliah.';

  @override
  String get next => 'Berikutnya';

  @override
  String get done => 'Selesai';

  @override
  String get scheduled => 'Terjadwal';

  @override
  String get khs => 'Kartu Hasil Studi';

  @override
  String get services => 'Layanan Akademik';

  @override
  String get lastGrades => 'Nilai Semester Terakhir';

  @override
  String get trend => 'Perkembangan IPS';

  @override
  String get search => 'Cari mata kuliah';

  @override
  String get all => 'Semua';

  @override
  String get mandatory => 'Wajib';

  @override
  String get elective => 'Pilihan';

  @override
  String get add => 'Tambah';

  @override
  String get remove => 'Hapus';

  @override
  String get seats => 'Kuota';

  @override
  String get prereq => 'Prasyarat';

  @override
  String get full => 'Kelas penuh';

  @override
  String get noPrereq => 'Prasyarat belum lulus';

  @override
  String get conflict => 'Jadwal bentrok';

  @override
  String get overLimit => 'Melebihi batas SKS';

  @override
  String get autosaved => 'Draft tersimpan otomatis.';

  @override
  String get submit => 'Ajukan KRS';

  @override
  String get submitConfirm => 'Ajukan KRS? Setelah diajukan tidak bisa diubah.';

  @override
  String get cancel => 'Batal';

  @override
  String get draft => 'Draft';

  @override
  String get submitted => 'Menunggu persetujuan';

  @override
  String get approved => 'Disetujui';

  @override
  String get revision => 'Perlu revisi';

  @override
  String get rejected => 'Ditolak';

  @override
  String get history => 'Riwayat KRS';

  @override
  String get classes => 'Kelas Saya';

  @override
  String get studentList => 'Mahasiswa';

  @override
  String get gradeTab => 'Nilai';

  @override
  String get searchStudent => 'Cari mahasiswa';

  @override
  String get enterScores => 'Input nilai';

  @override
  String get weights => 'Atur bobot';

  @override
  String get publishGrades => 'Publikasikan nilai';

  @override
  String get published => 'Dipublikasikan';

  @override
  String get finalScore => 'Nilai akhir';

  @override
  String get save => 'Simpan';

  @override
  String get notEntered => 'Belum lengkap';

  @override
  String get weightTotalErr => 'Bobot harus bilangan positif dan totalnya 100.';

  @override
  String get scoreRangeErr => 'Nilai harus 0 sampai 100.';

  @override
  String get incompleteErr => 'Masih ada nilai yang kosong.';

  @override
  String get lockedErr => 'Nilai sudah dipublikasikan dan dikunci.';

  @override
  String get publishConfirm =>
      'Publikasikan nilai? Mahasiswa langsung bisa melihatnya.';

  @override
  String get savedOk => 'Tersimpan.';

  @override
  String get publishedOk => 'Nilai dipublikasikan.';

  @override
  String get teachingToday => 'Mengajar Hari Ini';

  @override
  String get authNetworkError =>
      'Koneksi ke layanan autentikasi gagal. Coba lagi.';

  @override
  String get authProfileInvalid =>
      'Profil akademik tidak tersedia atau akun nonaktif.';

  @override
  String get authLocalConfigRequired =>
      'Konfigurasi Supabase lokal tidak valid. Periksa URL dan key publik.';

  @override
  String get accountCohort => 'Tahun masuk';

  @override
  String get accountCreate => 'Buat akun';

  @override
  String get accountDuplicate =>
      'Email atau identitas akademik sudah terdaftar.';

  @override
  String get accountEdit => 'Edit akun';

  @override
  String get accountInitialPassword => 'Password awal (minimal 12 karakter)';

  @override
  String get accountName => 'Nama lengkap';

  @override
  String get accountProgram => 'Program studi';

  @override
  String get accountRefresh => 'Muat ulang';

  @override
  String get accountSave => 'Simpan';

  @override
  String get accountDisabled => 'Nonaktif';

  @override
  String get accountEnabled => 'Aktif';

  @override
  String get noAcademicRecords => 'Belum ada data akademik.';

  @override
  String academicField(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'academic_year_id': 'Tahun akademik',
      'academic_years': 'Tahun akademik',
      'active': 'Aktif',
      'capacity': 'Kapasitas',
      'class_id': 'Kelas',
      'class_lecturers': 'Penugasan dosen',
      'class_schedules': 'Jadwal',
      'code': 'Kode',
      'course_classes': 'Kelas',
      'course_id': 'Mata kuliah',
      'course_prerequisites': 'Prasyarat',
      'courses': 'Mata kuliah',
      'credits': 'SKS',
      'curricula': 'Kurikulum',
      'curriculum_courses': 'Mata kuliah kurikulum',
      'curriculum_id': 'Kurikulum',
      'ends_at': 'Jam selesai',
      'ends_on': 'Tanggal selesai',
      'faculties': 'Fakultas',
      'faculty_id': 'Fakultas',
      'label': 'Label',
      'lecturer_id': 'Dosen',
      'name': 'Nama',
      'prerequisite_id': 'Prasyarat',
      'program_id': 'Program studi',
      'required': 'Wajib',
      'room_id': 'Ruangan',
      'rooms': 'Ruangan',
      'section': 'Paralel',
      'semester_id': 'Semester',
      'semesters': 'Semester',
      'starts_at': 'Jam mulai',
      'starts_on': 'Tanggal mulai',
      'study_programs': 'Program studi',
      'weekday': 'Hari (Senin 1 – Minggu 7)',
      'other': '$field',
    });
    return '$_temp0';
  }

  @override
  String get loginAcademicIdentityMissing =>
      'Identitas akademik akun belum lengkap. Hubungi admin.';

  @override
  String get loginInvalidRole => 'Peran akun tidak dikenali. Hubungi admin.';
}
