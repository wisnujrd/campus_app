// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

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
}
