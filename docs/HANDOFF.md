# Status terkini · 2R-1 selesai. Tunggu izin 2R-2. Stage 2D ditunda.

## Arsip audit awal


Tujuan unit audit adalah menetapkan baseline sebelum Admin melalui pemeriksaan kode, Git, tes, build dan enam dokumen. Batas sesi hanya audit, pengujian dan dokumentasi. Jangan mulai 2D atau memperbaiki aplikasi tanpa persetujuan pengguna.

Baseline main a8f4a2b bersih saat mulai. Dokumen baru adalah AGENTS.md serta docs/PROJECT_PROGRESS.md, docs/HANDOFF.md, docs/PROJECT_AUDIT.md, docs/DECISIONS.md dan docs/CHANGELOG.md.

Flutter tidak tersedia di PATH PowerShell. Gunakan flutter.sdk dari android/local.properties dan bin/flutter.bat. Pemeriksaan versi awal dalam sandbox tertahan. SDK berhasil berjalan dengan akses cache di luar workspace. Analyze bersih dan 5 tes lulus dengan --no-pub. Build Web berhasil. flutter build apk --debug --no-pub menghasilkan build/app/outputs/flutter-apk/app-debug.apk (153062629 byte, exit 0) meski ada pesan Daemon compilation failed dari Kotlin. Ulangi build saat verifikasi lingkungan berikutnya dan telusuri cache incremental bila berulang. Belum ada uji UI di perangkat/browser.

Dua dokumen rekonstruksi docs/PROJECT_INSTRUCTIONS.txt dan docs/STAGE_02_INSTRUCTIONS.txt muncul saat audit, sudah dibaca dan tidak diubah. Keduanya serta enam dokumen audit belum dilacak Git. git diff --check atas file terlacak tidak menunjukkan perubahan isi. Tidak ada perubahan config, source aplikasi atau database remote.

Audit awal sudah diterima. ERD fisik belum dipulihkan. Lihat checkpoint 2R di bawah.

## Stage 2R · Remediation sebelum 2D
- Stage 2R-1 disetujui untuk stabilisasi shared mock data, validasi, dan otorisasi.
- Stage 2R-2 menunggu konfirmasi untuk penyelesaian fitur mahasiswa dan dosen yang belum lengkap.
- Stage 2R-3 direncanakan untuk pengujian integrasi lintas role. Admin tetap ditunda.

Unit A dimulai. Tujuan dan batasnya adalah isolasi mahasiswa sesuai sesi, KRS tervalidasi di repository, prasyarat lulus dan dashboard kosong. Kriteria selesai berupa tes dua mahasiswa, penolakan mutasi tidak valid, dashboard tanpa jadwal/tagihan dan analyze bersih. Unit B berikutnya mencakup otorisasi dosen dan roster.

### 2R-1 A selesai
Analyze tanpa temuan, flutter test 9/9 lulus (--no-pub). Isolasi profil, KRS saat tambah dan submit, nilai gagal, SKS lulus dan dashboard kosong teruji di repository. File terkait di lib/features adalah academic/{academic_models,academic_page,academic_providers,academic_repository}, dashboard/{student_summary,student_dashboard,dashboard_repository}, grades_page, study_plan_page dan lecturer_repository (lookup kelas bersama). Di lib/shared berubah mock_database, entities dan app_providers. Tes stage_02b, stage_02c dan remediation_student. Belum diuji interaktif.

### 2R-1 B dimulai
Tujuan unit terakhir adalah membatasi baca/tulis kelas dosen, menyamakan peserta dengan enrollment dan menguji dua dosen. Kriteria selesai berupa penolakan lintas kelas tanpa perubahan data, jumlah mengikuti roster, analyze dan suite lulus. Sesudah itu berhenti sebelum 2R-2.

### 2R-1 B selesai · 15 Desember 2026
Otorisasi baca/tulis, komponen dan peserta, validasi skor dan bobot, roster dari enrollment, penggantian profil dan logout teruji. Berkas unit B mencakup shared/mock/mock_database.dart, academic_repository.dart, lecturer_models.dart, lecturer_repository.dart, class_detail_page.dart, test/remediation_lecturer_test.dart dan test/remediation_session_test.dart. DECISIONS dan PROJECT_AUDIT diperbarui.

Tiga lint curly_braces_in_flow_control_structures pada pemeriksaan awal sudah diperbaiki. Hasil akhir flutter analyze --no-pub bersih, flutter test --no-pub -r expanded 13/13 lulus (8 baru), dart format 20 file tanpa perubahan pada pemeriksaan terakhir dan git diff --check bersih. Build platform dan uji UI tidak diulang pada 2R-1. Belum ada commit atau push. Berhenti di sini sampai pengguna mengonfirmasi 2R-2.

