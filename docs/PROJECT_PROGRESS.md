# Progres KampusOne · 15 Desember 2026

Pengguna menyatakan Stage 1, redesign, 2A, 2B dan 2C selesai. Checklist mengukur bukti teknis pada a8f4a2b terhadap dua instruksi rekonstruksi di docs. Lihat PROJECT_AUDIT.md untuk pemetaan ERD konseptual dan batas pengujian.

## Stage 1 dan redesign
- [x] Struktur Flutter, analisis statis dan eksekusi suite unit.
- [x] Token, tema terang/gelap, shell adaptif dan katalog ID/EN tersedia di kode.
- [ ] Bandingkan dengan desain resmi dan uji tampilan Android/Web, kedua bahasa dan tema.

## Stage 2A
- [x] Repository login demo mahasiswa dan beberapa kasus guard lulus tes.
- [ ] Uji login/logout tiga peran, profil, pengaturan, URL langsung, tombol kembali dan isolasi sesi melalui UI.
- [ ] Auth nyata dan pemulihan kata sandi belum tersedia. Konfirmasi tahap integrasi backend.

## Stage 2B · sebagian dalam simulasi
- [x] Tes ringkasan awal, aturan pemilihan KRS, pengajuan dan penguncian.
- [ ] Uji UI akademik, tambah/hapus KRS, jadwal harian/mingguan, filter nilai dan IPK.
- [ ] Rekonsiliasi backlog README 2B dengan acuan resmi termasuk presensi, UKT, e-learning, surat, notifikasi, detail pertemuan, simulasi IPK dan profil.

## Stage 2C · sebagian dalam simulasi
- [x] Tes repository IF501, validasi tertentu, publikasi ke mahasiswa dan SKS.
- [ ] Uji UI beranda, pencarian peserta, jadwal, perubahan bobot, input, publikasi dan penguncian.
- [ ] Verifikasi cakupan presensi/QR, rekap, materi, tugas, pengumpulan, umpan balik dan pertemuan yang belum tersedia.

## Berikutnya
- [x] Stage 2R-1 selesai pada mock. Lihat hasil di bawah.
- [ ] Stage 2D Admin menunggu izin. Dashboard statistik, akun mahasiswa/dosen, master akademik, keputusan KRS beserta catatan dan enrollment, tagihan/transaksi, pengumuman tertarget belum diimplementasikan.
- [ ] Stage 2E integrasi dan pengujian akhir sesuai README 2A. Uji lintas peran dan regresi platform.

- [ ] Stage 3 fondasi database setelah verifikasi skema fisik.
- [ ] Stage 4 integrasi fungsional Supabase termasuk Auth, otorisasi server dan RLS.
- [ ] Stage 5 pengujian akhir.

- [x] Audit source dan ERD konseptual, analyze, lima tes unit, build Web dan APK debug selesai. Ada error daemon Kotlin meski APK berhasil. Detail di HANDOFF.md.

## Stage 2R · Remediation sebelum 2D
- [x] Stage 2R-1 selesai untuk stabilisasi shared mock data, validasi, dan otorisasi.
- [ ] Stage 2R-2 menunggu konfirmasi untuk penyelesaian fitur mahasiswa dan dosen yang belum lengkap.
- [ ] Stage 2R-3 direncanakan untuk pengujian integrasi lintas role. Admin tetap ditunda.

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
