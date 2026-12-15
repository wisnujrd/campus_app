# Stage 2C, bagian 1: dosen (dashboard, kelas, nilai)

## File baru
- lib/features/classes/{models,repositories,providers,pages}/ (5 file)
- lib/features/dashboard/pages/lecturer_dashboard.dart
- test/stage_02c_test.dart

## File yang ditimpa
nav_items.dart, app_router.dart, auth_repository.dart, mock_database.dart,
entities.dart, academic_repository.dart, app_id.arb, app_en.arb

Tidak ada dependency baru. Jalankan: flutter gen-l10n, analyze, test, lalu run (mode demo).

## Skenario dosen (andi.wijaya@kampus.ac.id / demo123)
1. Beranda: jumlah kelas dan mahasiswa, jadwal mengajar hari ini.
2. Kelas Saya, IF501: cari mahasiswa, lihat jadwal.
3. Tab Nilai: Atur bobot (total harus 100), Input nilai (0-100).
4. Publikasikan nilai: ditolak jika ada nilai kosong, terkunci setelah terbit.

## Skenario integrasi
Isi nilai UAS semua mahasiswa, publikasikan, logout, masuk sebagai Budi:
Nilai & IPK menampilkan Semester 5 (IF501), SKS lulus 99, IPK ikut berubah.
Pada Budi, jika halaman nilai sudah terbuka sebelumnya, buka ulang halamannya.

## Belum tersedia di 2C
Presensi dosen (sesi, QR dinamis, rekap), manajemen materi, tugas, submission,
feedback, daftar pertemuan. Halaman mahasiswa untuk presensi dan E-Learning
juga belum ada, sehingga integrasinya belum bisa diuji.
Komponen nilai hanya bisa diubah bobotnya (nama tetap).
Dosen demo mengampu satu kelas (IF501) dengan 6 mahasiswa.
Teman sekelas Budi hanya data daftar kelas dan tidak bisa login.

## Catatan
Data di memori. Belum dijalankan dengan Flutter SDK.
