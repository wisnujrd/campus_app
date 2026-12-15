# Riwayat terverifikasi

## 15 Desember 2026 · perubahan lokal sesi audit
- Menambah AGENTS.md dan lima dokumen di docs (PROJECT_PROGRESS, HANDOFF, CHANGELOG, DECISIONS, PROJECT_AUDIT) untuk baseline, bukti pengujian dan kontinuitas.
- Tidak ada implementasi Admin atau perbaikan aplikasi. Hasil pengujian tercatat di PROJECT_AUDIT.md.

## Riwayat Git lokal sebelum audit
Urutan dari lama ke baru berdasarkan git log. Subjek commit tidak menyatakan hasil pengujian atau penerimaan tahap.

| Commit | Subjek asli |
|---|---|
| 13a1823 | Initial commit |
| e44356b | Stage 2B bagian 1 |
| 6db3f09 | Sebelum Stage 2C-1 |
| a8f4a2b | Update generated localization files |

Riwayat path lib/features/classes menunjuk 6db3f09 meskipun judulnya menyebut sebelum 2C. Perubahan a8f4a2b menyentuh tiga berkas Dart lokalisasi hasil generasi.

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
