// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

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
      'Autentikasi Supabase belum diintegrasikan. Gunakan mode demo.';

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
}
