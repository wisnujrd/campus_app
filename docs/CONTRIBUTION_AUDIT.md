# Integrasi kontribusi KampusOne

Baseline 9e7f576, 15 Desember 2026. ZIP di Downloads yang dilampirkan memiliki root campus/. Saat audit references/ dan docs/CONTRIBUTION_UI_INSTRUCTIONS.txt belum ditemukan. Panduan tambahan dibaca dari teks lampiran. Pemeriksaan memilih hanya Dart, ARB, manifest dan konfigurasi analisis di direktori sementara terpisah. Perbandingan teks mengabaikan CRLF. Tidak ada bukti asal commit ZIP. Kecocokan sebagian dengan 13a1823 menunjukkan basis lama, bukan bukti pasti siapa penulisnya.

| Lokasi relatif | Perubahan | Fungsi | Risiko konflik | Keputusan | Alasan |
|---|---|---|---|---|---|
| lib/features/elearning/pages/elearning_page.dart | Baru, pencarian dan kartu kelas | Temukan kelas dan materi | Kelas statis termasuk IF602, persentase dan tugas contoh | Adaptasi pencarian dan daftar baca saja | Gunakan enrollment dan ringkasan yang ada. Tanpa progres, tugas atau unduhan fiktif |
| features/schedule/pages/schedule_page.dart di lib | Kalender, strip tanggal, kartu | Pilih hari | Desember 2026 dan bahasa tetap | Adaptasi kalender dengan minggu dari provider | Harian dan mingguan tetap ada |
| lib/features/academic/pages/academic_page.dart | Kartu statistik, layanan dan nilai | Ringkasan | Nilai statis | Ambil pola visual saja | Pertahankan AcademicView dan SKS lulus |
| lib/features/dashboard/pages/student_dashboard.dart | Aksi kartu materi | Navigasi | Asumsi data selalu ada | Ambil aksi kartu | Pertahankan null safety |
| lib/features/dashboard/{models/student_summary,repositories/dashboard_repository}.dart | Model cocok 13a1823, ringkasan lama | Jadwal dan tagihan | firstWhere tanpa fallback dan hitung semua SKS | Tolak | Lindungi 2R-1 |
| lib/features/auth serta shared/providers/app_providers.dart | Login dan repository Supabase | Autentikasi | Di luar izin, sesi lama | Tolak | Demo eksplisit dan isolasi profil tetap |
| lib/features/profile/pages/profile_page.dart | Ikon berlatar dan chevron | Hierarki menu | Warna terang tetap | Adaptasi dengan tema | Mendukung mode gelap |
| lib/shared/widgets/ui.dart dan core/theme/app_tokens.dart | borderColor, CampusHeader, warna peringatan | Kartu dan header | Menghapus token yang dipakai | Gabungkan properti dan pola ke komponen yang ada | Hindari header ganda |
| lib/core/router/{app_router,nav_items}.dart | Route baru, nav_items cocok 13a1823 | Akses halaman | Route 2B/2C hilang | Tambah tujuan mahasiswa saja | Guard dan tujuan lain tetap |
| lib/shared/{mock/mock_database,models/entities}.dart | Cocok 13a1823 | Seed dan entitas | Kehilangan remediasi | Tolak | Versi workspace lebih lengkap |
| lib/l10n | ARB lama tanpa kunci baru, generated lama | Terjemahan | Kehilangan ID/EN | Pertahankan sumber lokal dan regenerasi | Hindari regresi |
| pubspec.yaml, pubspec.lock, analysis_options.yaml | Manifest sama, lock berbeda, pengecualian lint | Toolchain | Pergeseran versi dan cakupan | Pertahankan lokal | Tidak perlu paket baru |
| test/widget_test.dart serta kode identik lain | Sama | Regresi | Tidak ada | Tidak disalin | ZIP tidak memuat lima berkas tes lain termasuk remediasi |
| lib/features/classes, grades, study_plan, academic dan dashboard | 13 berkas Dart lokal tidak ada di ZIP | Fitur yang sudah berjalan | Kehilangan fitur bila ditimpa | Pertahankan | Termasuk dashboard dosen dan repository |
| .dart_tool, build, konfigurasi lokal, platform dan metadata | Artefak termasuk cache browser | Tidak diperlukan | Privasi dan portabilitas | Tidak diimpor | Hanya kode aplikasi yang relevan |
| docs/design-system.md | Panduan layar 390 px, kartu putih, navigasi dan warna semantik | Acuan visual tambahan | Bahasa dan navigasi spesifik mahasiswa | Adaptasi | Pertahankan dua bahasa dan tujuan tiap peran |
| supabase/migrations/0001_initial_schema.sql | 14 tabel, mengaktifkan RLS tanpa definisi CREATE POLICY | Skema awal | profiles.role tunggal, tidak ada revision_required, approval atau komponen nilai | Simpan sebagai referensi di ZIP saja | Rekonsiliasi ERD pada Stage 3, jangan eksekusi |
| .github/modernize | Hook lokal dan telemetri | Perkakas pengembangan | Tidak terkait aplikasi | Abaikan | Tidak disalin atau dijalankan |

HEAD ZIP menunjuk refs/heads/master tanpa ref branch atau packed-refs yang bisa dipakai. Tidak ada common ancestor yang dapat ditetapkan. Perbandingan berkas teks platform yang terlacak dan diperiksa tidak menunjukkan perubahan isi setelah normalisasi CRLF. Metadata Git tidak diimpor.

Tidak ada perubahan skema, akun, transaksi remote maupun cakupan Stage 2R-2.
