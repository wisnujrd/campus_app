# Tampilan disesuaikan dengan download.png. Lihat unit 4 di akhir. Tunggu izin 2R-2.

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


## Kontribusi dan UI · unit 1
Mulai audit ZIP terhadap 9e7f576 (bersih). Tujuan hanya membandingkan berkas dan asal perubahan, lalu mencatat keputusan sebelum integrasi. Pengguna mengizinkan penyempurnaan visual setelah regresi lulus. 2R-2 dan 2D tetap ditunda.

Unit 1 selesai. Keputusan per berkas di docs/CONTRIBUTION_AUDIT.md. ZIP lampiran Downloads berbasis kode lebih lama. Satu halaman Dart baru, 18 berkas Dart workspace tidak ada di ZIP. Belum ada perubahan aplikasi atau pengujian.

Unit 2 dimulai. Integrasikan pencarian kelas, aksi materi dan kalender yang kompatibel dengan data aktif, lalu jalankan pub get, gen-l10n, analyze, tes dan diff sebelum unit visual.

Unit 2 selesai. app_router, student_dashboard, schedule_page, shared/widgets/ui, elearning_page, ARB ID/EN dan tiga hasil generasi diperbarui. test/contribution_test.dart menguji pencarian enrollment dan kalender. Pub get offline, gen-l10n, analyze, 15/15 tes dan diff --check berhasil. Lock dan dependency tetap.

Unit 3 dimulai. Tujuan adalah menyempurnakan tema, halaman dan menu sesuai fitur, lalu uji viewport dan build. Gambar belum ditemukan, gunakan deskripsi visual lampiran dan pola ZIP. Tidak menambah proses bisnis.

### Unit 3 selesai · 15 Desember 2026
Tema dan komponen bersama, navigasi per peran, login, dashboard mahasiswa dan dosen, akademik, jadwal, E-Learning, profil, tren dan kartu nilai diperbarui. Berkas utama di lib/core/{theme,router}, lib/shared/{layouts,widgets}, lib/features/{auth,dashboard,academic,schedule,elearning,profile,grades}, serta test/contribution_test.dart dan test/responsive_navigation_test.dart. Audit dan keputusan di CONTRIBUTION_AUDIT.md dan DECISIONS.md. Tidak ada perubahan repository, provider, model, manifest, lock atau tes lama.

Pengujian awal ukuran ponsel tidak mendeteksi NavigationBar saat memakai setSurfaceSize. Pengujian diperbaiki dengan tester.view.physicalSize dan devicePixelRatio 1. Hasil akhir analyze bersih dan 19/19 tes lulus, termasuk login ID/EN, pencarian, kalender dan rute utama tiga peran di 360, 390, 768, 1280, 1440 px. ID terang dan EN gelap diuji pada ukuran berbeda dengan font bawaan Flutter di tes. Web release dengan config lokal dan APK debug DEMO_MODE=true berhasil. Git diff --check bersih.

Batas verifikasi adalah belum ada screenshot ui_reference.webp untuk pembandingan visual, belum ada pengujian perangkat/browser interaktif dan font aplikasi belum diverifikasi secara visual. Dashboard admin tetap placeholder. E-Learning hanya pencarian dan daftar baca. Berikutnya cocokkan dengan gambar jika tersedia. Tunggu konfirmasi pengguna sebelum memulai 2R-2. Tidak ada commit, push atau perubahan remote.


### Unit 4 · pencocokan screenshot download.png
Gambar pengguna telah diterima setelah unit 3. Tujuan menyelaraskan header, ringkasan, login, kartu dan navigasi dengan screenshot pada halaman yang ada. Pertahankan alur mock, menu fungsional dan ID/EN. Verifikasi dengan analyze, tes viewport, build dan diff.

Unit 4 selesai. Referensi download.png sudah dilihat. Batas sebelumnya tentang gambar yang belum tersedia tidak berlaku lagi. Penyesuaian lib/core/theme, shared/widgets/ui.dart, login_page, student_dashboard, academic_page, profile_page, grades_page, grade_list, schedule_page dan elearning_page mencakup latar login bergelombang, header biru, kalender, ringkasan, baris nilai, chip semester dan navigasi. Tren tersedia lewat ikon grafik. Keputusan dicatat di DECISIONS.md. test/contribution_test.dart memeriksa pergantian semester dan tren.

Pemeriksaan awal menemukan import tak terpakai dan lint kurung kurawal. Keduanya diperbaiki. Hasil akhir flutter analyze --no-pub bersih, flutter test --no-pub 20/20 lulus termasuk viewport lima ukuran dan tiga peran, build Web release dan APK debug demo berhasil, git diff --check bersih. Belum ada verifikasi visual runtime pada perangkat/browser dengan font produksi. Gambar tidak mengubah cakupan bisnis. Tahap 2R-2 tetap menunggu izin.

