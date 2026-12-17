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
- [x] Stage 2D Admin Features tersedia dalam simulasi.
- [ ] Stage 2E integrasi dan pengujian akhir sesuai README 2A. Uji lintas peran dan regresi platform.

- [ ] Stage 3 fondasi database setelah verifikasi skema fisik.
- [ ] Stage 4 integrasi fungsional Supabase termasuk Auth, otorisasi server dan RLS.
- [ ] Stage 5 pengujian akhir.

- [x] Audit source dan ERD konseptual, analyze, lima tes unit, build Web dan APK debug selesai. Ada error daemon Kotlin meski APK berhasil. Detail di HANDOFF.md.

## Stage 2R · Remediation sebelum 2D
- [x] Stage 2R-1 selesai untuk stabilisasi shared mock data, validasi, dan otorisasi.
- [ ] Stage 2R-2 menunggu konfirmasi untuk penyelesaian fitur mahasiswa dan dosen yang belum lengkap.
- [x] 2R-3 Pengujian lintas role lulus dalam simulasi.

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

## Roadmap 2R-2 setelah persetujuan UI dan 2R-1
- [x] 2R-2A Presensi QR dinamis dan geofence selesai dalam simulasi.
- [x] 2R-2B Pembayaran UKT dan simulasi transaksi selesai dalam mode demo.
- [x] 2R-2C E-Learning, materi, tugas dan feedback dalam simulasi.
- [x] 2R-2D Surat digital dan notifikasi dalam simulasi.
- [x] 2R-2E Profil, dashboard, jadwal dan pengaturan diverifikasi dalam simulasi.

Awal unit A1 pada c4f3553 bersih. Audit proyek dan kontribusi sudah tercatat di PROJECT_AUDIT dan CONTRIBUTION_AUDIT. Tujuan A1 adalah model, store, kontrak QR/jam/lokasi dan repository serta tes isolasi, batas waktu dan geofence. Berikutnya A2 perangkat dan UI lalu A3 verifikasi. Tanpa backend remote.

A1 selesai. Model attendance, services/attendance_services, repositories/attendance_repository di lib/features/attendance, shared/mock/mock_database dan test/attendance_test.dart. Tujuh tes lulus. Empat lint blok if dibenahi, sesi diubah menjadi snapshot immutable untuk mencegah perubahan dari tampilan. Verifikasi ulang di A2. Jam presensi berjalan terpisah dari jam akademik tetap, token 30 detik sejak pembukaan. Demo memakai pertemuan 1–16, satu sesi aktif per kelas, 1–1440 menit, radius positif maksimal 10 km, satu kehadiran per enrollment dan pertemuan meski sesi dibuka ulang. Ini batas simulasi yang dapat disesuaikan.

A2 dimulai. Sasaran UI ID/EN dan provider lintas sesi, pilihan kamera dan lokasi perangkat terpisah dari simulasi, izin Android. pubspec dan lock menambahkan qr_flutter 4.1.0 untuk render, mobile_scanner 7.1.3 untuk kamera dan geolocator 14.0.2 untuk posisi sekali pakai. Registrant platform dihasilkan Flutter.

A2 selesai. Provider, attendance_page, session_form, scanner_page dan attendance_messages di lib/features/attendance, AndroidManifest, router/nav_items, kedua dashboard, ARB dan hasil gen-l10n, responsive_navigation_test dan attendance_flow_test diperbarui. Halaman mengikuti referensi presensi dengan kartu sesi, kontrol pemindaian dan riwayat. Kamera dan lokasi perangkat hanya dipanggil atas tindakan pengguna. Kegagalan tidak beralih otomatis ke simulasi.

Build awal gagal inferensi tipe provider. APK debug percobaan berikutnya terbentuk dengan peringatan Gradle/Kotlin. Pada suite awal 27/28 lulus, tes gestur menemukan siklus Riverpod saat membuka sesi. Perbaikan memakai revision notifier dan QR bersama di MockDatabase. Tes ulang alur UI 1/1 lulus termasuk izin lokasi ditolak, pergantian akun, rotasi QR dan rekap.

A3 dimulai. Verifikasi dua pengamat dalam satu proses, seluruh suite, analyze, diff, Web dan APK terbaru. Kamera, GPS fisik dan validasi server belum diverifikasi.

### 2R-2A selesai · 15 Desember 2026
A3 menambahkan ringkasan per kelas dan tes dua pengamat berbagi store pada test/attendance_flow_test.dart. Tes awal mengharapkan satu ringkasan, lalu diperbarui untuk memeriksa kesamaan nilai di dua bagian. Hasil akhir dart format 17 berkas tanpa perubahan, flutter analyze --no-pub bersih, flutter test --no-pub -r expanded 29/29 lulus (20 lama, 7 repository, 2 integrasi widget/provider). git diff --check bersih. Build Web release dan APK debug dengan DEMO_MODE=true berhasil. Release tetap menonaktifkan demo melalui AppConfig. APK di build/app/outputs/flutter-apk/app-debug.apk.

Jam dan validasi milik klien, bukan bukti presensi produksi. Data hanya dalam proses, tidak tersinkron antartab atau perangkat. Pengujian kamera dan GPS fisik serta browser langsung belum dilakukan. Tindak lanjut uji perangkat dan konfirmasi kebijakan demo. Berhenti sebelum 2R-2B sampai mendapat persetujuan. Tidak ada commit, push atau perubahan Supabase remote.

### 2R-2A · tambahan tampilan proyektor
Tujuan menampilkan QR ukuran besar khusus dosen, nama kelas dan dua hitung mundur tanpa nama peserta. Gunakan rute layar penuh aplikasi pada navigator utama dengan repository, jam dan token yang sama. Verifikasi pergantian QR, kondisi sesi berakhir dan kembali tanpa menutup sesi. Batas tetap simulasi lokal.

Tambahan mode proyektor 2R-2A selesai. attendance_page.dart dan projector_page.dart memakai jam dan token sesi yang sama. Tampilan hanya untuk dosen, dengan QR berkontras tinggi, nama mata kuliah, nomor pertemuan dan dua timer. Tombol keluar atau Esc tidak menutup sesi. QR hilang saat sesi berakhir. Katalog ID/EN dan hasil gen-l10n diperbarui. test/attendance_flow_test.dart memeriksa layar 1280 × 720, ukuran QR >550 px, rotasi 30 detik, Esc, kedaluwarsa dan akses mahasiswa.

Satu lint blok if diperbaiki. Analyze akhir bersih, 30/30 tes lulus, build web --debug dan apk --debug dengan DEMO_MODE=true berhasil, git diff --check bersih. Belum ada uji proyektor fisik dari jarak kelas. Area penuh aplikasi tetap mengikuti jendela browser. Sinkronisasi laptop–HP dan validasi server menunggu Supabase. Tidak ada perubahan aturan geofence, enrollment atau duplikasi. 2R-2B tetap menunggu konfirmasi.

### Stage 2R-2B · aturan transaksi
Pengguna menyetujui 2R-2B. Unit pertama mencakup model, gateway mock, isolasi dan transisi repository. Unit berikutnya mencakup UI dan integrasi ringkasan. Pembayaran penuh saja sampai kebijakan cicilan disepakati.

Repository dan gateway mock tersedia. Transaksi pending dipakai ulang, status terminal tidak ditimpa dan keberhasilan memperbarui bill yang sama. Nominal mengikuti tagihan. Unit UI dimulai dengan metode, riwayat, bukti, hitung mundur dan ringkasan lintas halaman. Verifikasi masih berjalan.

Unit UI selesai pada lib/features/finance, router, Dashboard dan Akademik. Halaman memakai kartu tagihan, dialog checkout dan pembatalan, referensi demo, countdown 15 menit, riwayat dan bukti digital. Katalog ID/EN ditambah. QRIS berupa alur demo tanpa QR yang dapat dibayar. Tidak ada dependency baru. Unit verifikasi dimulai dengan lima tes repository dan perluasan tes navigasi responsif. Untuk sandbox, siapkan otorisasi server, nominal otoritatif, referensi idempotent yang persisten, verifikasi webhook, rekonsiliasi, retry, dan kredensial server. Cicilan, denda, biaya admin dan pemblokiran KRS belum ditetapkan.

Verifikasi kode UKT. Setelah koreksi tipe kontrol simulasi dan overflow pemilih metode, analyze bersih dan 35/35 tes lulus, termasuk 30 tes sebelumnya dan lima tes pembayaran. Navigasi UKT diuji pada viewport 360, 390, 768, 1280 dan 1440. File aplikasi milik modul finance, shared mock store, router, ringkasan Akademik dan Dashboard, serta ARB dan output lokalisasi. Tes di payment_test dan responsive_navigation_test. Build final sedang berjalan.

Stage 2R-2B selesai. Build Web debug dan APK Android debug dengan DEMO_MODE=true berhasil pada revisi akhir. Analyze bersih, 35/35 tes lulus dan git diff --check bersih. Hasil fisik belum diuji pada perangkat. Transaksi mock hanya tersimpan dalam proses yang sama. Sandbox memerlukan adapter asinkron dan validasi server. Tunggu izin 2R-2C.

### Perbaikan runtime bukti UKT
Telusuri benturan penyimpanan status ExpansionTile dan posisi gulir SelectableText. Verifikasi reproduksi dan koreksi melalui tes widget VM dan Chrome.

Perbaikan runtime UKT. ExpansionTile menyimpan bool dengan PageStorageKey ID transaksi. EditableText di dalam SelectableText membaca kunci leluhur yang sama sebagai double? di ScrollPosition.restoreScrollOffset baris 538. Reproduksi versi lama pada VM gagal 4/4, termasuk setelah checkout sukses. Kunci PageStorage tambahan pada referensi transaksi memisahkan offset dari status panel. Payment dan Bill memiliki tipe statis dan tidak memerlukan konversi. Hot reload bukan syarat reproduksi. Analyze bersih, Flutter VM 39/39 lulus dan diff --check bersih. Tes checkout memeriksa pending, sukses, gagal, kedaluwarsa, batal serta konsistensi tagihan. Chrome sedang diperiksa.

Verifikasi akhir bug UKT. Flutter VM 39/39 lulus dan analyze bersih. Chrome headless diluncurkan dari runner, tetapi DevTools mencatat HTTP 404 pada canvaskit/chromium/canvaskit.js dan canvaskit.wasm sehingga tes browser tidak selesai. Hentikan percobaan browser yang tertahan. Tidak ada hasil lulus browser atau uji hot reload langsung. Gunakan restart penuh saat membandingkan ulang karena penyimpanan widget dan transaksi demo bersifat lokal. 2R-2C tetap menunggu konfirmasi.

### 2R-2C · audit dan materi
Chrome untuk bukti UKT dikonfirmasi lulus oleh pengguna. File instruksi khusus belum ada di workspace, sehingga lampiran pengguna menjadi acuan. E-Learning sebelumnya hanya daftar baca dan metadata materi dashboard. Pertemuan serta enrollment memakai model bersama. Unit materi mencakup data, publikasi, dan progres. Unit berikutnya mencakup tugas, feedback, pengumuman dan UI.

Materi dan progres memakai learningItems dan learningProgress pada MockDatabase. Repository tugas, pengumpulan, nilai dan pengumuman memakai enrollment yang sama. Validasi pertemuan, kepemilikan, deadline, ukuran file dan nilai berada di repository. Demo membatasi metadata hingga 10 MiB, menerima revisi sebelum deadline selama belum dinilai, dan menolak kiriman lewat deadline. Nilai tugas terpisah dari nilai akhir. Unit UI dimulai.

UI E-Learning tersedia pada route mahasiswa dan dosen dengan komponen KampusOne, detail pertemuan, editor, file lokal via file_selector serta tautan via url_launcher. Dashboard memakai materi dan tugas dari store bersama. File demo menyimpan metadata saja. Kebutuhan backend meliputi bucket privat, pemilik objek, RLS/policy Storage, signed URL, upload/download dan penghapusan, validasi jenis/ukuran server serta FK metadata. Unit pengujian dimulai.

Regresi E-Learning lulus. Analyze bersih setelah koreksi deklarasi jam, tipe role nullable dan kurung blok. Flutter test 43/43 lulus, mencakup 39 kasus lama, tiga tes repository dan satu alur widget progres. File utama ada di lib/features/elearning/{models,repositories,services,providers,pages}, shared mock store, Dashboard, router, ARB dan hasil generasi, serta test/learning_test.dart dan test/contribution_test.dart. Build platform sedang berjalan.

Build Web dan APK debug mode demo berhasil. Android melaporkan galat daemon Kotlin dengan stack cache incremental, kemudian menghasilkan APK dan exit 0. file_selector 1.0.3 ditambahkan untuk memilih file. url_launcher 6.3.2 dijadikan dependency langsung untuk tautan eksternal. Perubahan registrant berasal dari Flutter. Sinkronisasi antarperangkat dan penyimpanan permanen menunggu Supabase. Tidak ada perubahan ERD fisik atau layanan remote. Tahap 2R-2D menunggu persetujuan.

Tes widget Chrome 2R-2C tidak selesai. Chrome headless diluncurkan dan server runner mengembalikan HTTP 404 untuk canvaskit/chromium/canvaskit.js dan canvaskit.wasm. Percobaan dihentikan. Verifikasi runtime browser dan pemilih file fisik ditangguhkan, sedangkan 43 tes Flutter VM lulus dan kedua build demo terbentuk.

### 2R-2D · audit dan workflow
Instruksi khusus tidak ditemukan di docs. Lampiran pengguna menjadi acuan. Surat dan notifikasi masih placeholder. Unit berikutnya menambah workflow dan dokumen simulasi serta notifikasi privat pada store demo. ERD fisik belum tersedia.

Workflow surat, penyimpanan notifikasi dan akses penerima sudah dibuat. Mahasiswa boleh menyimpan draf, mengajukan ulang jika diminta revisi, dan membatalkan sebelum pemeriksaan. Admin demo memverifikasi dari submitted, meminta revisi atau menolak dengan catatan, menyetujui, lalu menerbitkan. Unit pratinjau dokumen dan Notification Center dimulai.

Unit dokumen dan Notification Center selesai pada UI. Dokumen memakai nomor simulasi dan pratinjau teks terpilih. Admin demo punya akses verifikasi terbatas. Integrasi event mencakup pengajuan KRS, buka/hasil presensi, hasil UKT, publikasi materi/tugas/pengumuman, feedback, nilai final, status surat, dan pengingat tugas saat membuka pusat notifikasi. Keputusan KRS menunggu 2D. Unit tes dimulai.

2R-2D implementasi tersedia di administration, notifications, shared mock store, repository event, router, dashboard, katalog ID/EN dan test/campus_services_test.dart. Pengingat tanpa scheduler disetel 24 jam sebelum deadline, diperiksa saat Notification Center dibuka, melewati tugas yang sudah dikumpulkan dan deduplikasi per tenggat. Pratinjau surat simulasi memakai metadata profil dan timeline. Tidak ada ekspor PDF atau QR verifikasi pada unit ini. Backend membutuhkan tabel jenis/pengajuan, riwayat status, kewenangan penerbit, penomoran resmi, template institusi, tanda tangan elektronik, verifikasi, Storage privat, signed URL dan RLS. Notifikasi backend membutuhkan pemrosesan event server dengan idempotency, Realtime, scheduler dan RLS. Notifikasi penerima admin untuk KRS dan surat menunggu workflow admin yang lebih luas.

Analisis bersih dan 47/47 tes lulus, termasuk seluruh 43 regresi sebelumnya dan empat kasus baru. Perbaikan mencakup jalur import tes, lint kurung blok, dan pembaruan badge melalui microtask ketika riwayat UKT menemukan transaksi kedaluwarsa saat render. Tes widget meliputi kirim formulir dari profil aktif, rujukan yang hilang, buka notifikasi, dan pratinjau dokumen terbit. Build demo telah berhasil pada pemeriksaan awal. Build ulang revisi akhir sedang berjalan.

Stage 2R-2D selesai dalam simulasi. Build ulang Web dan Android debug dengan DEMO_MODE=true berhasil pada revisi akhir. Analyze bersih, 47/47 tes lulus dan git diff --check bersih. Runtime browser dan perangkat fisik belum diverifikasi. Runner Chrome pada tahap sebelumnya mengembalikan 404 untuk aset CanvasKit. Tidak ada hasil uji browser baru yang diklaim. Tahap 2R-2E menunggu persetujuan.

### 2R-2E · audit dan prioritas
Profil baru menampilkan email, pengaturan tanpa info aplikasi, jadwal dosen tanpa halaman kalender, status batas jam berbeda dan KRS memakai label Semester 6 tetap. Kartu mahasiswa, transkrip dan unduh PDF tidak ditetapkan pada acuan requirement. Prioritas simulasi adalah profil aktif, navigasi jadwal, indikator dashboard dan konsistensi semester. Skema fisik ERD belum tersedia.

Unit profil/pengaturan menampilkan NIM/NIDN, prodi, tahun masuk, semester dan kelas dari profil aktif, serta info aplikasi dan tautan pusat notifikasi. Tema dan bahasa tetap preferensi tampilan per proses yang belum disimpan lintas restart. Fakultas dan status akademik tidak diperkirakan dari data yang tidak tersedia. Unit dashboard dan akademik dimulai.

Unit dashboard/jadwal memakai data akademik, presensi, tugas, pengumuman dan surat dari provider yang sudah ada. Jadwal dosen memakai kalender bersama dan membuka detail kelas yang diampu. Jam selesai memakai batas eksklusif yang sama dengan dashboard. Semester KRS diambil dari pengajuan. KHS, aturan nilai, UKT, presensi dan publikasi tidak diganti. Unit surat memilih mempertahankan pratinjau karena acuan tidak menetapkan ekspor. Unit regresi dan matriks dimulai.

2R-2E verifikasi. Flutter pub get offline dan gen-l10n berhasil. Analyze bersih dan Flutter VM 50/50 lulus, termasuk 47 tes sebelumnya. Tiga tes baru mencakup isolasi profil, kalender dosen pada akhir jam, dan toggle bahasa serta tema. Tes navigasi lama memeriksa lima ukuran viewport dan tiga peran. Matriks tersedia di FEATURE_COMPLETENESS_MATRIX.md, rencana 2R-3 di STAGE_2R_3_SCENARIOS.md. Perubahan meliputi profil, pengaturan, kedua dashboard, kalender, route, label semester KRS dan nilai, katalog ID/EN serta jam mock yang dapat diinjeksi untuk tes. Build awal berhasil. Revisi akhir sedang dibangun ulang.

2R-2E difinalisasi. Analyze bersih, 50/50 tes, diff bersih, Web dan APK demo berhasil. Profil, kalender dosen, batas waktu, pilihan bahasa/tema, matriks fitur dan skenario tersedia. Unit 2R-3 dimulai. UI keputusan KRS masih pending 2D. Runtime fisik tetap belum diperiksa.

2R-3 selesai pada cakupan simulasi. Analyze bersih, 52/52 tes lulus, diff bersih. Matriks di INTEGRATION_TEST_MATRIX.md memisahkan keputusan KRS UI Pending Admin dan sinkronisasi Pending Backend. Unit 2D dimulai dengan repository berotorisasi, dashboard, akun dan master data. Workflow KRS dan UKT menyusul.

Unit akun dan master data. Repository mengelola profil, identitas unik, penonaktifan, master relasional, mata kuliah, kelas, ruang, jadwal, penugasan dan kapasitas. Akun admin-created memakai kredensial demo bersama yang sudah ada tanpa menyimpan password per akun. Semester aktif dapat dipilih untuk menyajikan jadwal term yang tepat. KRS, billing, monitoring dan pengumuman dihubungkan ke UI pada unit berikutnya.

Unit operasi KRS, UKT, surat dan monitoring. Admin dapat membuka daftar, memutus KRS dengan validasi ulang, mengaktifkan semester, mengatur tagihan dan meninjau transaksi, memverifikasi surat, melihat rekap kelas dan menerbitkan pengumuman bertarget. Approval membuat enrollment tepat sekali. Jadwal kelas baru tampil pada semester yang diaktifkan, agar jadwal dua semester tidak tercampur. Admin menerima notifikasi pengajuan. Audit mencatat pelaku, waktu, tindakan, referensi dan alasan tanpa kredensial. Unit verifikasi dimulai.

Unit 2D monitoring, audit dan verifikasi. Halaman admin surat memakai repositori sebelumnya serta pencarian dan notifikasi ke admin saat pengajuan. Monitor kelas memberi roster, riwayat sesi, rekap dan status publikasi secara baca saja. Pengumuman bertarget dapat ditarik dengan konfirmasi. Jadwal dosen memfilter semester aktif, sementara riwayat kelas tetap di modul nilai. Suite awal 58/58 lulus. Perbaikan analyzer mencakup impor ValueKey dan kurung blok. Build dan regresi revisi akhir dimulai.

2D revisi akhir. Data prodi sekarang dibaca dari master di profil, dashboard dan snapshot surat baru. Tes admin memverifikasi perubahan nama prodi dan relasi mata kuliah pada kurikulum, serta penguncian penghapusan saat relasi dipakai. Tabel pengguna digunakan di desktop dan kartu pada viewport kecil. Analyze bersih, 58/58 tes lulus, diff bersih. Build ulang artefak masih berjalan.

Stage 2D selesai dalam simulasi. Pub get offline dan gen-l10n berhasil. Analyze bersih, 58/58 tes lulus, git diff --check bersih. Build Web debug dan APK Android debug mode demo berhasil pada revisi akhir. Dokumen kesiapan tersedia di INTEGRATION_TEST_MATRIX.md, FEATURE_COMPLETENESS_MATRIX.md dan MANUAL_TEST_CHECKLIST.md. Runtime browser dan perangkat fisik tidak diuji. Runner Chrome pernah terhambat CanvasKit 404 pada tahap sebelumnya. Status akademik institusional dan pengaturan KRS per kurikulum di luar aturan demo; konfirmasi ERD dan aturan resmi pada integrasi. Stage 2E menunggu izin.

Gate Stage 2E dimulai dari 46880ba dan working tree bersih. Gunakan 58 regresi yang ada, fokus pada hasil tiga role, role guard, KRS/enrollment dan bukti UKT. Verifikasi pub get, lokalisasi, analyze, test, diff, Web dan APK sebelum menulis migrasi. ERD fisik masih belum ditemukan. Lingkungan tidak menyediakan docker, psql atau Supabase CLI pada PATH. Alternatif PostgreSQL lokal PGlite sedang disiapkan untuk verifikasi SQL terisolasi.

Stage 2E lulus pada tingkat simulasi dari 46880ba. Pub get offline, gen-l10n, analyze, 58 tes Flutter, build Web dan APK debug dengan DEMO_MODE=true, serta diff check berhasil. Chrome headless kembali terhambat CanvasKit 404 pada dua aset. Checklist dan matriks diperbarui. Stage 3 dimulai berdasarkan acuan ERD konseptual. Unit skema menggunakan UUID, scope FK majemuk, Rupiah integer dan Asia/Jakarta untuk jadwal lokal. SQL diuji pada mesin PostgreSQL PGlite terisolasi dengan stub Auth/Storage.

Unit skema dan RLS. Dua migrasi membuat identitas/master/KRS serta modul kampus, lalu migrasi ketiga memasang RLS. Profil memakai PK Supabase Auth dan peran server. Enrollment, presensi, nilai, materi dan tugas memakai FK scope majemuk. Authenticated membaca sesuai scope. Mutasi kritis dipisahkan ke fungsi dengan izin eksplisit. Berikutnya fungsi transaksi, Storage, seed dan tes lokal.

Unit fungsi dan Storage selesai. KRS memakai penguncian tabel konservatif, validasi dan perubahan atomik. RPC hasil presensi dan pembayaran dibatasi service_role, RPC keputusan KRS dan surat memeriksa identitas aktif. Bucket privat memakai policy restriktif dan signed URL melalui layanan backend. Seed sintetis disediakan. Unit verifikasi sekarang memakai PostgreSQL PGlite terisolasi dengan stub Auth/Storage.

## 16 Desember 2026 · Final Integration dan Database Foundation

- [x] Stage 2E · Gate simulasi lulus. Analisis bersih, 58 tes lulus, build Web dan Android debug demo berhasil. Uji Chrome headless tertahan CanvasKit HTTP 404. Perangkat fisik masih pending.
- [x] Stage 3 · ERD fisik usulan, kamus data, tujuh migrasi, 42 tabel, 41 policy, enam bucket privat, RPC, seed dan panduan integrasi tersedia.
- [x] Stage 3 · Tes runtime database dari kosong, seed, constraint, isolasi role, SQL Storage dan fungsi transaksi lulus pada PostgreSQL PGlite dengan stub Auth/Storage.
- [ ] Stage 3 · Verifikasi native Supabase, uji transaksi dua koneksi, dan konfirmasi kebijakan resmi. Status verifikasi parsial.
- [ ] Stage 4 · Menunggu persetujuan.

### Riwayat kontribusi main sebelum integrasi

- [x] Stage 3 · Verifikasi native Supabase lokal: migrasi dan seed, native_smoke dan native_full, 34 pemeriksaan HTTP Auth/PostgREST/Storage, serta KRS dua koneksi (commit dan rollback) lulus pada 16 Desember 2026.
- [ ] Stage 3 · Konfirmasi kebijakan resmi kampus (kurikulum, nilai mutu, status akademik, surat, geofence, settlement terlambat) dan uji beban lock KRS. Tidak bisa diselesaikan dari kode.
- [ ] Stage 4 · Disetujui pengguna pada 16 Desember 2026 dan dikerjakan per unit. Unit Auth, tampilan fitur yang belum terhubung, notifikasi, surat digital dan UKT tahap baca selesai. Repository akademik, dosen dan admin dikerjakan di branch stage-4-integration. Repository fitur lain belum.

Regresi akhir Stage 3 lulus. Analyze bersih, 58/58 tes Flutter lulus, build Web dan APK debug DEMO_MODE=true berhasil, git diff --check bersih. Harness PostgreSQL PGlite lulus ulang.

### Stage 3 Final Verification · Unit 1

Mulai dari branch wisnu bersih. Target stack lokal; uji native dari seed sintetis, HTTP, transaksi paralel, Storage dan regresi tanpa mengubah konfigurasi Flutter. Docker 29.10.2 Linux tersedia setelah menambahkan direktori bin Docker Desktop ke PATH proses. Node 26.8.1, npm 11.19.0 dan CLI 3.6.0 sesuai lock. DO_NOT_TRACK=1 menghindari percobaan tulis telemetry. CLI start sedang berjalan; periksa status layanan dan migrasi berikutnya.

### Stage 3 Final Verification · Checkpoint startup

Image PostgreSQL/Auth/PostgREST/Storage/Realtime telah ditarik. Startup menunggu image tambahan. Suite lokal diperluas pada supabase/tests untuk HTTP Auth/PostgREST/Storage, rollback SQL native, dan contention dengan dua koneksi. Regresi PGlite lulus ulang dengan tambahan skenario. Flutter pub get, gen-l10n, analyze, 58 tes, Web debug demo lulus; APK sedang diproses. Berikutnya pastikan target native segar dan jalankan migrasi, seed dan suite.

### Stage 3 Final Verification · Unit 2

PostgreSQL 17.12, Auth, PostgREST, Storage, Realtime dan Studio berjalan pada Docker. Startup dari volume baru menerapkan tujuh migrasi dan seed. native_catalog.sql menunjukkan 42 tabel ber-RLS, 41 kebijakan, 24 fungsi, 5 trigger dan 6 bucket privat. Publication Realtime tidak berisi tabel KampusOne. CLI 3.6 legacy menerima status tanpa --stack. Reset hanya pada volume fixture lokal yang baru dibuat. Berikutnya jalankan smoke, HTTP dan contention.

### Stage 3 Final Verification · Unit 3 dan 4

Reset CLI 3.6 menargetkan loopback 127.0.0.1:54322 dan lulus. Smoke dan suite transaksi berurutan lulus pada PostgreSQL native. HTTP menemukan seed Auth lama tidak dapat dikelola oleh GoTrue karena instance_id kosong dan timestamp nullable. Seed lokal kini mengisi instance dan field GoTrue yang dibutuhkan tanpa password. Lima akun seed berhasil login, dan akun tanpa profil dibatasi. Runner HTTP kemudian berhenti saat mem-parsing respons 204 RPC void. Parser diperbaiki, seed akan di-reset untuk verifikasi ulang. Source Flutter dan migrasi tetap utuh.

### Stage 3 Final Verification · Unit 5

Runner native lengkap lulus setelah perbaikan seed dan penanganan respons RPC void. Auth lima akun, logout, RLS HTTP, batas mutasi, Storage API (MIME, ukuran, CRUD, signed URL dan expiry), serta tiga contention independen lulus. Realtime service sehat; tidak ada publikasi domain dalam scope Stage 3. Menambahkan smoke baca/tulis HTTP untuk setiap bucket lalu mengulang suite dan membersihkan fixture lokal.

### Stage 3 Final Verification · Unit 6 dan 7

Seluruh suite native lulus ulang dengan smoke HTTP keenam bucket. Reset terakhir memulihkan seed, dengan nol password fixture aktif dan nol objek uji. Stack lokal dibiarkan berjalan. PostgreSQL, Auth, PostgREST, Storage, Realtime dan Studio tersedia. Vector opsional restart karena jalur jaringan Docker log collector tidak terjangkau. Pengujian inti berhasil tanpa mengubah pengaturan Docker.

Perubahan di supabase/seed.sql dan supabase/tests meliputi kompatibilitas fixture GoTrue, katalog, business logic, Auth/Storage HTTP, dan dua koneksi. Runbook ada pada docs/database/SUPABASE_LOCAL_DEVELOPMENT.md. Matriks, audit, keputusan, changelog dan checklist sudah diperbarui. Tidak ada perubahan skema, grant atau policy. Stage 3 terverifikasi native untuk cakupan fondasi. Stage 4 menunggu persetujuan. Untuk mengecek ulang, gunakan runner Node dari panduan pada stack fixture lokal.

Regresi setelah reset akhir lulus. flutter pub get, gen-l10n, analyze, 58/58 tes, build Web dan APK debug DEMO_MODE=true serta git diff --check berhasil. API dan Studio lokal tersedia pada loopback 54321 dan 54323.

## Stage 4A · Gate lokal

Migrasi 008–009 diterapkan. Edge campus-accounts terbukti lewat HTTP dengan role nyata, duplikasi email/identitas, status, dan retry partial yang tidak memiliki profil. Tes Flutter VM koneksi native 2/2 termasuk sesi aplikasi, role, logout, dan isolasi. Analyze bersih. Regresi 59 lulus (58 sebelumnya dan tes key publik), 1 tes native opt-in dijalankan terpisah. Modul belum terintegrasi dikunci pada mode backend. Unit 4B dimulai dengan RPC KRS, nilai dan master, lalu repository akademik/kelas dan UI admin. Browser/perangkat dan build kedua mode diperiksa pada regresi akhir.

## Stage 4B · Unit master, KRS dan nilai

Migrasi 010–013 menambah RPC KRS/grade, master/relasi, FK eksplisit roster dan penawaran semester aktif. Iterasi awal memperbaiki sintaks CASE SQL dan katalog penawaran sebelum draft; RLS roster tetap terpisah dan diuji. Adapter Flutter memakai query PostgREST dengan sesi aktif. HTTP end-to-end dan tes Flutter native lulus untuk account admin, master/kursi/KRS, keputusan admin, roster, jadwal, nilai terkunci dan publikasi, serta data dibaca dari client lain. View backend memblokir modul lanjutan. Berikutnya Stage 3 regression, build keempat target, audit dokumentasi dan smoke browser.

## Stage 4 · Unit verifikasi akhir

Flutter pub get, gen-l10n, analyze, 59 tes reguler dan 2 tes terarah dengan backend lokal lulus. Tes opt-in native dilewati pada suite reguler dan dijalankan lewat runner. Build Web/APK debug untuk demo dan Supabase lokal berhasil. Bundle Web terverifikasi memuat publishable key tanpa nilai secret/service role/JWT secret lokal. ADB tidak menemukan perangkat aktif. Regresi Postgres native Stage 3 dan PGlite lulus. Uji Chrome headless sedang ditelusuri terpisah; build lulus tidak dipakai sebagai bukti runtime interaktif.

## Checkpoint akhir Stage 4A dan 4B

4A dan 4B terverifikasi pada cakupan lokal melalui HTTP, SQL dan adapter Flutter. Chrome headless dengan resource web dibundel lulus untuk pemuatan aplikasi, pemulihan sesi Supabase nyata setelah reload, guard rute admin dari sesi mahasiswa, serta kegagalan dan pemulihan API. Browser memakai sesi fixture yang diterbitkan GoTrue; pengetikan login dan alur klik manual tetap tercantum di checklist. Android debug terbangun pada kedua mode; ADB tidak menemukan perangkat aktif.

Katalog PostgreSQL 17.12 menunjukkan 14 migrasi, 43 tabel ber-RLS, 42 policy, 34 fungsi, 6 trigger dan 6 bucket privat. Aplikasi terintegrasi melalui Edge campus-accounts, repository Auth/Academic/Lecturer/Admin dan dashboard. Fixture sudah dibersihkan. API lokal sehat dan Edge tersedia pada runner lokal. Cara mengulang tersedia pada docs/architecture/STAGE4_LOCAL_INTEGRATION.md. Stage 4C, semua operasi remote, dan penerapan aturan kampus resmi menunggu persetujuan.

## Riwayat historis tim - 10355a5

Lihat [riwayat tim](CHANGELOG.md) untuk verifikasi 001-007 dan Auth sebelum penggabungan.


## Merge Stage 4A/4B - terverifikasi

11 konflik selesai dan 18 auto-merge diperiksa. Regresi database, Auth, akademik, Chrome, kedua Web dan kedua APK debug lulus. Tes fisik ADB Reverse pending. Stage 4C/4D menunggu persetujuan.

### Riwayat kontribusi main sebelum integrasi

- [x] Lingkungan · Supabase lokal (kampusone-local) dipilih sebagai backend pengembangan sebelum Stage 4. Tujuh migrasi dan seed terpasang, Auth/PostgREST/Storage lokal menjawab. Perintah pembuat config.json lokal teruji. Setiap anggota memakai config.json sendiri. Supabase remote belum diperiksa.
- [x] Stage 4 · Auth Supabase: login, profil sesi dari profiles, pemulihan sesi, logout server dan pesan galat ID/EN. Tes adapter, sesi, halaman login dan integrasi lokal lulus. Uji browser terhadap stack lokal lulus. Build APK tertahan instalasi NDK yang tidak lengkap di mesin ini.
- [x] Stage 4 · Tampilan fitur yang belum terhubung: di mode backend halaman tanpa repository Supabase menampilkan pesan ID/EN "belum terhubung ke server" tanpa exception mentah, stack trace atau pesan akses yang keliru. Galat lain memakai pesan umum terlokalisasi. 110 tes lulus. Uji browser tiga peran terhadap stack lokal lulus. Crash /finance akibat ProviderException Riverpod 3 dan retry provider pembayaran di mode backend ikut diperbaiki.
- [x] Stage 4 · Notifikasi Supabase: Pusat Notifikasi membaca notifications milik pengguna lewat RLS, menghitung belum dibaca dan menandai baca lewat RPC mark_notifications_read. Mode demo tetap memakai store mock. 122 tes lulus, tes lokal dua mahasiswa sementara lulus 2/2 dan uji browser mahasiswa serta admin terhadap stack lokal lulus. Realtime dan lencana beranda di mode backend belum.
- [x] Stage 4 · Surat digital Supabase: mahasiswa membuat draf, mengubah, mengajukan dan membatalkan surat lewat RPC baru save_letter. Admin meninjau, meminta revisi, menolak, menyetujui dan menerbitkan lewat transition_letter, dan dokumen simulasi dibaca dari issued_letters. Mode demo tetap memakai store mock. Migrasi baru hanya dipasang ke stack lokal. 133 tes lulus, tes lokal dua mahasiswa dan satu admin sementara lulus 3/3, dan uji browser mahasiswa serta admin terhadap stack lokal lulus. Lampiran ditunda.
- [x] Stage 4 · UKT Supabase tahap baca: halaman Pembayaran UKT membaca tagihan dan riwayat transaksi mahasiswa lewat RLS. Di mode backend, kontrol bayar disembunyikan dan halaman menyatakan pembayaran online belum terhubung. Mode demo tetap memakai store mock. 144 tes lulus, tes lokal dua mahasiswa sementara lulus 4/4 dan uji browser ID/EN terhadap stack lokal lulus. Transaksi lewat fungsi server belum.

## Roadmap hasil integrasi

| Tahap | Status | Cakupan |
| --- | --- | --- |
| Stage 1 | Verified | Fondasi proyek, baseline historis |
| Stage 2 | Verified | Simulasi lintas role, regresi Flutter |
| Stage 3 | Verified | Fondasi PostgreSQL lokal |
| Stage 4A | Verified | Auth, sesi, akun admin |
| Stage 4B | Verified | Master akademik, KRS, enrollment, jadwal, nilai, dashboard |
| Stage 4C | Mock only | Presensi aplikasi; RPC tersedia, Realtime domain belum |
| Stage 4D | Mock only | E-Learning aplikasi; bucket privat tersedia |
| Stage 4E | Partially implemented | Tagihan dan riwayat UKT lokal baca saja. Sandbox menunggu keputusan pengguna |
| Stage 4F | Partially implemented | Notification Center dan surat lokal; lampiran, PDF/download dan Realtime belum |
| Stage 4G | Partially implemented | Regresi integrasi lokal tersedia, lintas modul penuh menunggu adapter |
| Stage 4.5 | Missing | Final UI/UX polishing |
| Stage 5 | Missing | Final testing dan deployment |


Gate integrasi lokal lulus. Enam konflik selesai dan 45 path auto-merge diperiksa. Baseline siap untuk merge commit dan PR setelah persetujuan. Android fisik masih pending.

## Stage 4C
- Baseline PR #7 sudah masuk main. Migrasi maju presensi tersedia; validasi lokal dan penyambungan Flutter berlangsung.

- Flutter presensi backend sudah terhubung ke RPC dan Realtime. Regresi Flutter, tes native lintas akun, dan build masih dalam verifikasi.

- [x] Stage 4C: upgrade dan fresh fixture 16 migrasi, validasi native, scoped history, dua sesi mahasiswa dan dua dosen pada WebSocket, serta reconnect lulus.
- [x] Regresi Flutter dan opt-in, empat build debug, audit artefak, serta smoke Chrome termasuk rute presensi.
- [ ] Penerimaan fisik HP/laptop bersama pengguna. Commit dan push branch fitur diizinkan setelah pengujian otomatis.

- Smoke Chrome menemukan gate rute presensi dari baseline tim. Allowlist backend diperbarui khusus /attendance; build lokal dan smoke diulang.

## Stage 4C-R
- R1: migrasi planning dan preview/edit admin ditulis; verifikasi lokal berlangsung.

- R2: migrasi workflow dan UI admin/dosen serta notifikasi tersedia. Upgrade migrasi R1/R2 pada Supabase lokal berhasil; tes perilaku masih berjalan.

- R3: Supabase lokal menerima migrasi integrasi. Jadwal, deep link pertemuan, pemilihan presensi, dan KRS sudah dihubungkan. Regresi lintas peran serta demo masih diverifikasi.

- [x] Upgrade dan fresh fixture R4, native SQL/HTTP/Realtime, 153 reguler dan 16 opt-in.
- [x] Empat build debug, pemeriksaan artefak, Chrome admin/dosen/mahasiswa, dan git diff selesai.
- [ ] Penerimaan fisik kamera, GPS dan proyektor lintas perangkat bersama pengguna.

- Publikasi Stage 4C-R di branch fitur diizinkan pengguna sebelum penerimaan fisik.

## Stage 4C-R Completion
- C1 selesai: audit sumber aktual dan aturan AGENTS diperbarui.
- C2: wizard backend dan override tanggal atomik ditulis; verifikasi menyusul.

- C3: direktori kelas terhubung ke detail pertemuan, roster dan penugasan. Endpoint kandidat memeriksa konflik sebelum pemilihan.

- C4: rekap hadir/belum hadir diperjelas. C5 verifikasi sedang berjalan.

- C5 otomatis: analyzer, 154 reguler, 16 opt-in, native upgrade/fresh fixture dan pengujian HTTP lulus. Penerimaan fisik dan UX pengguna masih terbuka.

- Pemeriksaan visual Chrome awal pada desktop dan mobile memicu koreksi label pencarian dan pemisahan wizard dari navigasi utama. Build dan screenshot final diulang.

- [x] C5: verifikasi Chrome dan empat build final, scan paket serta Git diff lulus.
- [ ] Penerimaan fisik dan UX pengguna. Stage 4D menunggu persetujuan checkpoint Git.

## Stage 4D
- 4D-1: audit terarah selesai. Fondasi Stage 4C-R Completion ada di 6da73f3. Endpoint backend E-Learning sedang dikerjakan.

- 4D-2/3/4: kontrak daftar kelas, detail pertemuan, publikasi, progres, pengumpulan/revisi dan penilaian telah ditulis. Validasi dijalankan setelah Storage siap.

- 4D-5: private Storage, upload aktual, validasi ukuran dan signature file, serta signed URL terhubung ke repository backend. Pengujian runtime menyusul.
- 4D-6: kelas dan tab E-Learning, editor dosen, pengumpulan/penilaian dan notifikasi backend dihubungkan.

- 4D-7: tes HTTP lokal pertama lulus. Regresi, build dan runtime Chrome berjalan.

- Migrasi lokal dan fresh fixture terverifikasi, termasuk E-Learning HTTP dan adapter Dart. Regresi native dan opt-in modul lama lulus.
