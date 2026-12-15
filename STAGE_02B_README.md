# Stage 2B, bagian 1: Akademik, KRS, Jadwal, Nilai

## File baru
- lib/features/academic/{models,repositories,providers,pages}/...
- lib/features/study_plan/{models,pages}/...
- lib/features/schedule/pages/schedule_page.dart
- lib/features/grades/{pages,widgets}/...
- test/stage_02b_test.dart

## File yang ditimpa
app_router.dart, mock_database.dart, dashboard_repository.dart, ui.dart, app_id.arb, app_en.arb

Tidak ada dependency baru.

## Menjalankan
    flutter gen-l10n
    flutter analyze
    flutter test
    flutter run -d chrome --dart-define-from-file=config.json --dart-define=DEMO_MODE=true

## Skenario uji (akun budi.santoso@kampus.ac.id / demo123)
1. KRS: tambah IF601, lalu IF602 tertolak karena bentrok.
2. IF603 tertolak (prasyarat), IF604 tertolak (penuh).
3. Tambah IF605 dan IF606, lalu IF607 melebihi 9 SKS.
4. Ajukan KRS: status menjadi menunggu persetujuan dan tidak bisa diubah.
5. Jadwal: mode harian dan mingguan. Nilai: ganti semester.

## Belum tersedia
Presensi, UKT, E-Learning, Surat Digital, Notifikasi, pembaruan Beranda
(NIM, IPS, status KRS dll), pengaturan Profil, filter semester di KRS,
detail pertemuan, komponen nilai, simulasi IPK. Persetujuan KRS ada di 2D.

## Catatan
Data hanya di memori. Batas 9 SKS adalah konfigurasi demo.
Belum dijalankan dengan Flutter SDK.
