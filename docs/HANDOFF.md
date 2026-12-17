# Stage 4A dan 4B terverifikasi lokal. Stage 4C menunggu persetujuan.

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


## Roadmap 2R-2 setelah persetujuan UI dan 2R-1
- 2R-2A Presensi QR dinamis dan geofence (disetujui).
- 2R-2B Pembayaran UKT dan simulasi transaksi (tunggu izin).
- 2R-2C E-Learning, materi, tugas dan feedback.
- 2R-2D Surat digital dan notifikasi.
- 2R-2E Penyempurnaan dashboard, profil, pengaturan dan fitur tersisa.

Awal unit A1 pada c4f3553 bersih. Audit proyek dan kontribusi sudah tercatat di PROJECT_AUDIT dan CONTRIBUTION_AUDIT. Tujuan A1 adalah model, store, kontrak QR/jam/lokasi dan repository serta tes isolasi, batas waktu dan geofence. Berikutnya A2 perangkat dan UI lalu A3 verifikasi. Tanpa backend remote.

A1 selesai. Model attendance, services/attendance_services, repositories/attendance_repository di lib/features/attendance, shared/mock/mock_database dan test/attendance_test.dart. Tujuh tes lulus. Empat lint blok if dibenahi, sesi diubah menjadi snapshot immutable untuk mencegah perubahan dari tampilan. Verifikasi ulang di A2. Jam presensi berjalan terpisah dari jam akademik tetap, token 30 detik sejak pembukaan. Demo memakai pertemuan 1–16, satu sesi aktif per kelas, 1–1440 menit, radius positif maksimal 10 km, satu kehadiran per enrollment dan pertemuan meski sesi dibuka ulang. Ini batas simulasi yang dapat disesuaikan.

A2 dimulai. Sasaran UI ID/EN dan provider lintas sesi, pilihan kamera dan lokasi perangkat terpisah dari simulasi, izin Android. pubspec dan lock menambahkan qr_flutter 4.1.0 untuk render, mobile_scanner 7.1.3 untuk kamera dan geolocator 14.0.2 untuk posisi sekali pakai. Registrant platform dihasilkan Flutter.

A2 selesai. Provider, attendance_page, session_form, scanner_page dan attendance_messages di lib/features/attendance, AndroidManifest, router/nav_items, kedua dashboard, ARB dan hasil gen-l10n, responsive_navigation_test dan attendance_flow_test diperbarui. Halaman mengikuti referensi presensi dengan kartu sesi, kontrol pemindaian dan riwayat. Kamera dan lokasi perangkat hanya dipanggil atas tindakan pengguna. Kegagalan tidak beralih otomatis ke simulasi.

Build awal gagal inferensi tipe provider. APK debug percobaan berikutnya terbentuk dengan peringatan Gradle/Kotlin. Pada suite awal 27/28 lulus, tes gestur menemukan siklus Riverpod saat membuka sesi. Perbaikan memakai revision notifier dan QR bersama di MockDatabase. Tes ulang alur UI 1/1 lulus termasuk izin lokasi ditolak, pergantian akun, rotasi QR dan rekap.

A3 dimulai. Verifikasi dua pengamat dalam satu proses, seluruh suite, analyze, diff, Web dan APK terbaru. Kamera, GPS fisik dan validasi server belum diverifikasi.

### Cara memeriksa demo presensi
1. Gunakan flutter run -d chrome --dart-define=DEMO_MODE=true atau APK debug demo. Pilih akun dosen yang tersedia di layar login. Di Presensi pilih kelas, buka sesi, tentukan pertemuan, menit, radius dan titik pusat. Koordinat awal hanya contoh. Amati pergantian kode setelah 30 detik.
2. Logout lalu masuk sebagai mahasiswa pada aplikasi yang sama tanpa reload. Coba simulasi luar radius dahulu, kemudian dalam radius. Periksa riwayat dan login lagi sebagai dosen untuk melihat rekap. Tutup sesi dan periksa kembali daftar mahasiswa.
3. Untuk uji perangkat, set pusat yang sesuai dan arahkan kamera ke salinan QR yang masih berlaku dari proses tersebut, misalnya tangkapan layar pada layar lain. Gunakan izin kamera dan lokasi aktif. Browser memerlukan konteks aman seperti HTTPS atau localhost dan dukungan kamera, geolokasi dan pemindai Web. Jika ada penolakan, periksa izin dan coba ulang. Tidak ada fallback otomatis ke mode simulasi.
4. Instance aplikasi, perangkat atau tab terpisah tidak berbagi data. Muat ulang menghapus sesi dan riwayat. Akurasi lokasi bisa berubah. Tidak ada deteksi pemalsuan atau validasi server. Jangan gunakan untuk presensi resmi.

### 2R-2A selesai · 15 Desember 2026
A3 menambahkan ringkasan per kelas dan tes dua pengamat berbagi store pada test/attendance_flow_test.dart. Tes awal mengharapkan satu ringkasan, lalu diperbarui untuk memeriksa kesamaan nilai di dua bagian. Hasil akhir dart format 17 berkas tanpa perubahan, flutter analyze --no-pub bersih, flutter test --no-pub -r expanded 29/29 lulus (20 lama, 7 repository, 2 integrasi widget/provider). git diff --check bersih. Build Web release dan APK debug dengan DEMO_MODE=true berhasil. Release tetap menonaktifkan demo melalui AppConfig. APK di build/app/outputs/flutter-apk/app-debug.apk.

Jam dan validasi milik klien, bukan bukti presensi produksi. Data hanya dalam proses, tidak tersinkron antartab atau perangkat. Pengujian kamera dan GPS fisik serta browser langsung belum dilakukan. Tindak lanjut uji perangkat dan konfirmasi kebijakan demo. Berhenti sebelum 2R-2B sampai mendapat persetujuan. Tidak ada commit, push atau perubahan Supabase remote.

### 2R-2A · tambahan tampilan proyektor
Tujuan menampilkan QR ukuran besar khusus dosen, nama kelas dan dua hitung mundur tanpa nama peserta. Gunakan rute layar penuh aplikasi pada navigator utama dengan repository, jam dan token yang sama. Verifikasi pergantian QR, kondisi sesi berakhir dan kembali tanpa menutup sesi. Batas tetap simulasi lokal.

### Demo proyektor di laptop
Jalankan flutter run -d chrome --dart-define=DEMO_MODE=true. Dari akun dosen buka Presensi, buat sesi lalu pilih Mode proyektor. Pada layar lebar QR dan dua timer berdampingan. Untuk menutupi bilah browser gunakan layar penuh browser (F11 pada kebanyakan browser Windows). Esc di aplikasi atau tombol keluar mengembalikan kartu dosen tanpa mengakhiri sesi. Hentikan proyeksi sebelum kembali jika daftar peserta tidak boleh terlihat. Gunakan Tutup sesi di kartu dosen untuk mengakhiri presensi.

Simulasi tidak menyinkronkan laptop dan HP terpisah. Gunakan alur satu aplikasi di atas untuk demo. Pemindaian optik di HP terpisah tidak membuat data kehadiran di laptop. Integrasi lintas perangkat dan waktu server menunggu Supabase.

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

Untuk mencoba 2R-2C gunakan mode demo. Dosen membuka E-Learning dan memilih kelas untuk menerbitkan materi atau tugas pada satu pertemuan. Mahasiswa masuk pada proses aplikasi yang sama, memilih materi dan menandainya dipelajari atau mengirim metadata file tugas. Dosen dapat melihat kiriman dan menyimpan nilai serta feedback. Mahasiswa melihat hasil setelah kembali ke item tugas. Pergantian akun tidak mereset store. Restart mereset store.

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

## Checkpoint akhir · Stage 2E dan Stage 3 · 16 Desember 2026

Stage 2E lulus untuk simulasi. Stage 3 siap diperiksa pada stack native, dengan verifikasi parsial. Unit terakhir adalah regresi dan dokumentasi. Dari checkpoint 46880ba, diff hanya menyentuh dokumentasi dan fondasi SQL lokal. Lokasi utama adalah supabase/migrations, config.toml lokal, seed.sql, tests, docs/erd/CAMPUSONE_ERD.md, docs/database dan docs/architecture/SUPABASE_STAGE4_MAPPING.md.

Terakhir, 58 tes Flutter lulus dan analyzer bersih. Harness SQL lulus menggunakan PostgreSQL PGlite dengan identitas stub, seed, constraints, RLS, dan aksi bisnis. Untuk mengulang, set KAMPUSONE_PGLITE ke lokasi instalasi @electric-sql/pglite 0.3.15, lalu jalankan node supabase/tests/local_check.cjs. Build debug demo Stage 2E lulus. Chrome headless gagal memuat CanvasKit dengan HTTP 404.

Lanjutkan verifikasi SQL native dengan runbook docs/database/DATABASE_FOUNDATION.md setelah CLI, Docker dan psql tersedia. Prioritaskan contention KRS dua koneksi, Auth/JWT HTTP, PostgREST dan Storage HTTP. Konfirmasi aturan resmi kampus dan persetujuan sebelum Stage 4. config.json, Git remote, dan Supabase remote di luar perubahan ini.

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

Uji Chrome terarah terhadap checkout dan bukti pembayaran kembali tertahan pada loading. Pemeriksaan server runner mengembalikan HTTP 404 untuk canvaskit/chromium/canvaskit.js dan canvaskit.wasm. Runner dihentikan setelah diagnosis. Status uji browser terpisah dari suite Flutter VM dan build Web.

Regresi setelah reset akhir lulus. flutter pub get, gen-l10n, analyze, 58/58 tes, build Web dan APK debug DEMO_MODE=true serta git diff --check berhasil. API dan Studio lokal tersedia pada loopback 54321 dan 54323.

## Stage 4A · Unit 1 dan 2

Baseline stage-4-integration bersih. Tujuan unit: sambungkan konfigurasi lokal, Auth dan profil melalui repository, dengan route tertutup untuk modul yang masih mock. Kriteria unit: cabang mode eksplisit, key publik saja, sesi dan profil terverifikasi, regresi demo. Stage 4B mengikuti gate 4A.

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

## Unit verifikasi native Stage 3 · 16 Desember 2026

Tujuan: menjalankan tujuh migrasi dan seed pada stack Supabase lokal (Docker + Supabase CLI 3.6.0), lalu menguji native_smoke.sql, KRS dua koneksi simultan pada kursi terakhir kelas 034 (rencana 053/054, commit dan rollback), serta Auth JWT, PostgREST dan Storage melalui HTTP lokal. Batas: hanya stack lokal, tidak ada Supabase remote, config.json, commit atau push. Perubahan migrasi hanya bila ditemukan cacat, dicatat terpisah. psql host belum terpasang, sehingga psql dijalankan di dalam kontainer database. Kriteria selesai: reset bersih, smoke lulus, B ditolak setelah A commit dan B berhasil setelah A rollback dengan roster bertambah tepat satu, akses HTTP sesuai matriks akses, akun uji sementara dihapus atau stack direset.

### Selesai · semua kriteria terpenuhi

Docker 29.9.2 dan Supabase CLI 3.6.0 dipasang pengguna. Stack Supabase lokal lain (blackjack-live) memakai port yang sama, lalu dihentikan dengan backup volume atas persetujuan pengguna. Jalankan lagi stack itu dari foldernya bila diperlukan.

Hasil pada stack native dari seed segar:
- supabase start dan db reset --local menerapkan tujuh migrasi dan seed tanpa error.
- native_smoke.sql lulus. native_full.sql baru, padanan native local_check.cjs, lulus pada tujuh kelompok dan di-rollback. Helper reject dicek bisa gagal pada pernyataan yang tidak ditolak.
- native_contention.ps1 lulus. Commit: B menunggu ±4,5 detik lalu class_full, plan 053 approved, 054 submitted. Rollback: B approved, 053 submitted. Roster kelas 034 = 1 pada keduanya.
- native_http.ps1 lulus 34/34 pemeriksaan.
- Reset akhir dilakukan, 0 dari 6 user seed memiliki password.

Cacat yang ditemukan dan diperbaiki: user auth seed tidak terbaca GoTrue. instance_id NULL menyebabkan 404, kolom token dan created_at NULL menyebabkan 500. seed.sql kini mengisi kolom tersebut tanpa password. Stub auth.users di local_check.cjs diperluas agar insert dan update seed tetap valid.

Berkas berubah: supabase/seed.sql, supabase/tests/local_check.cjs, baru supabase/tests/{native_full.sql,native_contention.ps1,native_http.ps1}, docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md dan docs/database/DATABASE_FOUNDATION.md. Tidak ada perubahan Dart, migrasi, config.toml, config.json atau remote. Flutter analyze/test tidak dijalankan ulang karena tidak ada kode aplikasi yang berubah.

Belum diuji: harness PGlite setelah perubahan seed (paket @electric-sql/pglite tidak ada di mesin ini, perlu diunduh), uji beban lock KRS, Realtime dan Edge Functions. Folder supabase/.temp dan supabase/.branches dibuat CLI dan belum diabaikan Git. Belum ada commit atau push. Berikutnya konfirmasi kebijakan kampus dan persetujuan Stage 4.

## Unit Supabase lokal sebagai target pengembangan · 16 Desember 2026

Tujuan: memakai stack Supabase lokal (Docker) sebagai backend pengembangan sebelum Stage 4, sesuai pilihan pengguna. Anggota tim tidak berbagi satu project remote. Setiap anggota mengisi config.json lokalnya sendiri. Batas: hanya memeriksa stack lokal yang sudah berjalan dan menyiapkan cara mengisi config.json. Tidak ada perubahan Dart, migrasi, seed, Supabase remote, commit atau push. config.json tidak dibuat atau diubah agen. Kriteria selesai: tujuh migrasi tercatat di database lokal, seed termuat, Auth/PostgREST/Storage lokal menjawab, perintah pembuat config.json teruji tanpa mencetak secret.

### Selesai · semua kriteria terpenuhi

Stack lokal kampusone-local sudah berjalan di Docker 29.9.2 dengan Supabase CLI 3.6.0. supabase migration list menunjukkan tujuh migrasi 20261216000001 sampai 20261216000007 tercatat lokal dan di database. Database berisi 42 tabel public/campus_private, 41 policy, 6 bucket dan 6 RPC publik, sesuai catatan Stage 3. Seed termuat: 6 user Auth, 6 profiles, 3 students, 2 lecturers, 4 course_classes dan 5 study_plans. 0 user seed memiliki password. Auth health 200 (GoTrue v2.199.0) dan Storage version 200. PostgREST menolak anon pada faculties dan profiles dengan 401/42501, sesuai revoke di migrasi. Kontainer supabase_vector (pengumpul log) terus restart. Kontainer ini tidak dipakai aplikasi.

Pengecekan Supabase remote batal. Akun CLI pengguna hanya melihat satu project milik sendiri berstatus INACTIVE (paused), dan project kelompok berada di akun anggota lain. Pengguna memilih Supabase lokal. Perintah PowerShell untuk membuat config.json dari supabase status (API_URL dan PUBLISHABLE_KEY saja, UTF-8 tanpa BOM) diuji ke berkas scratchpad, lalu berkas uji dihapus. config.json proyek tidak dibuat agen. Isi perintah ada di DATABASE_FOUNDATION.md bagian config lokal.

Batas: aplikasi belum memakai Supabase. Tanpa DEMO_MODE, authRepositoryProvider dan repository fitur masih melempar StateError karena integrasi belum ada. Login lokal juga butuh password user seed, yang perlu diberikan lewat Admin Auth API saat Stage 4. 127.0.0.1 hanya berlaku untuk Chrome/Windows. Emulator Android memakai 10.0.2.2 dan perangkat fisik memakai IP LAN. flutter analyze/test tidak dijalankan karena tidak ada kode aplikasi yang berubah. db diff skema terhadap migrasi tidak dijalankan. Kecocokan dinilai dari riwayat migrasi dan jumlah objek.

Berkas berubah: docs/{HANDOFF,PROJECT_PROGRESS,DECISIONS}.md dan docs/database/DATABASE_FOUNDATION.md. Tidak ada perubahan Dart, migrasi, seed, config.json, Supabase remote, commit atau push. Berikutnya persetujuan Stage 4 dan pilihan fitur pertama, disarankan Auth.

## Unit Stage 4 · Auth Supabase · 16 Desember 2026

Disetujui pengguna. Tujuan: login email/password memakai Supabase Auth bila aplikasi berjalan tanpa DEMO_MODE dan config.json berisi URL serta publishable key. Akun dipetakan dari sesi terverifikasi dan baris profiles (id, full_name, role, active) dengan adapter role eksplisit. Akun nonaktif atau tanpa profil ditolak lalu sesinya dihapus. Logout membersihkan sesi lokal dan server. Sesi tersimpan dipulihkan saat aplikasi dibuka. Sesi yang diakhiri backend mengosongkan state. Pesan galat login ID/EN dipisah untuk kredensial salah, akun tidak tersedia, rate limit, jaringan dan galat tak terduga. Mode demo tetap memakai MockAuthRepository tanpa perubahan perilaku.

Batas: hanya Auth dan profil sesi. Repository fitur lain tetap mock/StateError. Reset password, provisioning akun oleh admin dan Realtime di luar unit. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push. Password uji hanya dibuat acak di stack lokal atau diketik pengguna lewat skrip, tidak disimpan di repo, dokumen maupun log.

Kriteria selesai: analyze bersih, seluruh tes lama tetap lulus, tes unit adapter (HTTP palsu) dan tes provider/halaman login lulus, uji integrasi ke Supabase lokal lulus dengan user sementara yang dibersihkan lagi, dan alur login, pemulihan sesi saat reload serta logout dicoba di browser terhadap stack lokal.

### Selesai dengan satu hambatan lingkungan

Implementasi: SupabaseAuthRepository (signInWithPassword, baca profiles di bawah RLS, adapter role eksplisit, pemetaan galat GoTrue/PostgREST/jaringan tanpa meneruskan pesan backend), restoreSession, signOut dan sessionEnded pada antarmuka AuthRepository, authModeProvider, snapshot Profile di SessionNotifier, pemulihan sesi di main.dart, dan halaman login yang mengikuti mode auth. Mode demo tidak berubah perilakunya.

Hasil:
- flutter analyze bersih. flutter test 84 lulus dan 5 dilewati. 58 tes lama tetap lulus. Baru 14 tes adapter dengan backend HTTP palsu, termasuk rate limit, offline, profil hilang/nonaktif, role asing, pemulihan dan event signedOut yang diputar ulang, serta 12 tes state sesi dan halaman login.
- supabase/tests/auth_local.ps1 lulus 5/5 terhadap stack lokal. Isinya login mahasiswa aktif dengan email huruf besar, pemulihan, logout yang mencabut refresh token di server, peta role admin, password salah, profil nonaktif, dan user Auth tanpa profil. Pembersihan menyisakan 0 profil dan 0 user Auth.
- Build Web release dengan config lokal di scratchpad berhasil (build/web kini berisi build itu). Di browser: password salah menampilkan pesan yang benar (GoTrue 400). Login admin dan mahasiswa membuka /dashboard dengan navigasi sesuai peran. Profil menampilkan nama dan email dari Supabase. Reload memulihkan sesi. Logout mengirim POST /auth/v1/logout (204), menghapus token di localStorage, dan reload tetap di login. Galat service worker di console berasal dari server statis uji dan tidak terkait.
- set_local_password.ps1 diuji lewat parameter -Password. Jalur ketik interaktif (Read-Host) tidak bisa diuji agen. Password pendek ditolak. User seed lokal kini memakai password uji acak dari agen yang sudah dibuang, jadi pengguna perlu menjalankan skrip ini sekali untuk memasang password sendiri.

Temuan:
- Di mode backend, Beranda mahasiswa menampilkan teks exception mentah beserta stack trace (Bad state: Supabase dashboard repository is not implemented yet). Penyebabnya empat tempat merender galat dengan Text('$e'): student_dashboard, lecturer_dashboard, classes_page dan academic_providers. Beranda admin menampilkan "Anda tidak memiliki akses" karena admin provider menolak semua mode non-demo. Keduanya perilaku lama yang kini terjangkau karena login backend berfungsi. Mapping Stage 4 melarang meneruskan isi exception.
- Build APK debug DEMO_MODE=true gagal di Gradle. Folder Android SDK ndk/27.0.12077973 hanya berisi .installer (instalasi terputus pukul 12:52, sebelum sesi ini). Perbaikannya menghapus folder itu agar AGP mengunduh ulang NDK, tetapi folder itu di luar repo, jadi menunggu persetujuan pengguna. gradle-wrapper.properties juga sudah diubah ke Gradle 9.7.1 sebelum sesi ini dan tidak disentuh.
- Lima file lama tidak lolos dart format (classes_page, lecturer_providers, campus_services, krs_rules, widget_test). Tidak diubah karena di luar unit.

Berkas berubah: lib/main.dart, lib/shared/providers/app_providers.dart, lib/features/auth/pages/login_page.dart, lib/features/auth/repositories/auth_repository.dart, baru lib/features/auth/repositories/supabase_auth_repository.dart, lib/l10n/{app_id,app_en}.arb dan tiga file hasil gen-l10n, pubspec.yaml, pubspec.lock, test/remediation_session_test.dart, baru test/{auth_supabase_test,auth_session_test,integration/supabase_auth_local_test}.dart, baru supabase/tests/auth_local.ps1 dan supabase/scripts/set_local_password.ps1, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md dan docs/database/DATABASE_FOUNDATION.md. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push.

Belum diuji: reset password, provisioning akun oleh admin, Realtime, perangkat Android, refresh token otomatis setelah satu jam, dan dua tab browser yang saling logout. Berikutnya: unit tampilan galat terlokalisasi untuk repository yang belum terintegrasi, lalu repository dashboard dan profil akademik.

## Resolusi merge ? checkpoint awal

HEAD 240abd8, MERGE_HEAD 10355a5, base 1e7efea. Tujuan: pertahankan 14 migrasi dan 4A/4B, selaraskan Auth, seed dan tes, tanpa commit.

Seed GoTrue digabung dengan metadata, token, dan kebijakan semester. PGlite seluruh migrasi lulus. Auth memakai satu kontrak bertipe, profil akademik wajib, injeksi client, revision guard dan logout serial. Runner native sedang berjalan pada stack fixture yang telah diperiksa 6 akun seed tanpa password, 4 kelas, 5 KRS, tanpa audit atau objek uji.


Checkpoint native: reset lokal dari kosong memuat 14 migrasi. SQL, HTTP, RLS, Storage, KRS setelah commit dan rollback, presensi dan UKT paralel lulus. ADB tidak menemukan perangkat aktif; dukungan loopback debug dipertahankan. Regresi Flutter dan build sedang berjalan.


Checkpoint integrasi: 11 konflik telah ditandai selesai secara selektif, HEAD dan MERGE_HEAD tetap sama. Tidak ada unmerged path. Analyze bersih. Native SQL tim juga lulus dan rollback. Runner Auth opt-in dan empat build debug masih berjalan. Berikutnya smoke Chrome dan peninjauan index akhir.


Checkpoint aplikasi: analyze bersih; suite reguler 86 lulus, 7 opt-in dilewati dan dijalankan lewat runner lokal. Enam tes Auth tim lulus dan fixture dibersihkan. Runner Stage 4A/4B lulus melalui HTTP, Flutter VM, dan Chrome headless untuk reload sesi, guard, putus/pulih jaringan. Bundle Web lokal menggunakan publishable key tanpa nilai secret. Dua tes race sesi ditambahkan setelah suite reguler dan diverifikasi terarah. Build Web demo dan kedua APK menyusul.

Chrome lulus ulang termasuk cleanup profil temporer. Putaran awal berhasil pada browser tetapi exit nonzero saat Node menghapus profil Windows (EPERM); fallback penghapusan memverifikasi direktori TEMP dan nama fixture. Dua tes baru untuk race logout/restore dan login bersamaan lulus pada suite Auth terarah 14/14.


Checkpoint akhir: Web demo, Web Supabase lokal, APK demo dan APK Supabase debug untuk ADB Reverse lulus. APK lokal memakai 127.0.0.1:54321. Tidak ada perangkat ADB aktif untuk pengujian fisik. Merge siap commit setelah persetujuan; HEAD 240abd8 dan MERGE_HEAD 10355a5 tetap. Stage 4C/4D menunggu persetujuan.

### Riwayat kontribusi main sebelum integrasi

## Unit Stage 4 · Tampilan fitur yang belum terhubung · 16 Desember 2026

Disetujui pengguna. Tujuan: di mode backend (tanpa DEMO_MODE), halaman yang repository Supabase-nya belum ada menampilkan pesan ID/EN "belum terhubung ke server". Saat ini halaman itu menampilkan exception mentah dengan stack trace, pesan "tidak memiliki akses" yang keliru untuk admin, atau keadaan lain yang menyesatkan. Galat lain menampilkan pesan umum terlokalisasi tanpa isi exception, sesuai mapping Stage 4.

Batas: tidak mengimplementasikan repository Supabase dan tidak mengubah perilaku mode demo. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push. Uji browser memakai akun sementara di stack lokal yang dihapus lagi, sehingga password user seed milik pengguna tidak disentuh.

Kriteria selesai: analyze bersih, semua tes lama lulus, ada tes baru untuk tampilan galat dan provider di mode backend, dan uji browser tiga peran pada stack lokal tidak menampilkan teks exception, stack trace atau pesan akses yang keliru.

Hasil: selesai. Tiga provider yang melempar StateError berbahasa Inggris (dashboard, akademik, dosen) kini melempar FeatureUnavailable (lib/core/errors/feature_unavailable.dart). Provider pembayaran dan presensi melakukan hal yang sama bila mode demo tidak aktif. PaymentIssue.forbidden dan AttendanceIssue.unavailable tetap dipakai untuk profil atau peran yang tidak cocok. ErrorStateView dan NotConnectedView di lib/shared/widgets/app_states.dart menampilkan "Belum terhubung · Fitur ini belum terhubung ke server." untuk FeatureUnavailable. Galat lain menampilkan "Data tidak dapat dimuat." dengan tombol Coba lagi, tanpa isi exception. Empat tempat yang merender Text('$e') dan jadwal dosen yang memakai teks e-learning kini memakai ErrorStateView. Admin, e-learning, presensi, pembayaran, surat dan notifikasi menampilkan NotConnectedView di mode backend, menggantikan pesan akses yang keliru, petunjuk "gunakan mode demo" dan daftar kosong. Mode demo tidak berubah.

Verifikasi: flutter analyze bersih. flutter test 110 lulus dan 5 dilewati. test/not_connected_test.dart (26 tes) mencakup causedBy, ErrorStateView ID/EN, kelima provider repository di mode backend beserta aturan retry Riverpod, dua puluh halaman untuk tiga peran, dan halaman admin di mode demo yang tetap menampilkan pesan akses untuk peran lain. Uji browser memakai build Web release dengan config lokal dan tiga akun sementara (mahasiswa, dosen, admin). Semua rute yang belum terintegrasi menampilkan pesan belum terhubung: 10 rute mahasiswa, 6 rute dosen, serta dashboard, enam halaman /admin, surat dan notifikasi untuk admin. Profil, pengaturan, login dan logout tetap berfungsi. Pada muatan halaman terakhir konsol tidak berisi Uncaught Error, hanya galat registrasi service worker dari server statis. Akun sementara dihapus: tersisa 6 user Auth dan 6 profil seed, 0 akun uji.

Temuan:
- Riverpod 3 membungkus galat provider dalam ProviderException saat ref.watch, ref.read atau container.read. Akibatnya on PaymentIssue di PaymentPage tidak pernah menangkap galat provider, dan /finance crash di mode backend. Ini bug lama sejak migrasi Riverpod 3. Diperbaiki dengan helper causedBy<T> (lib/core/errors/error_cause.dart) yang membuka bungkus ProviderException.
- Riverpod 3 mencoba ulang provider yang melempar Exception (backoff 200 ms, maksimal 10 kali), dan setiap kegagalan ulang tercatat sebagai Uncaught Error di konsol. PaymentIssue dan AttendanceIssue adalah Exception, jadi di mode backend provider pembayaran terus dicoba ulang. FeatureUnavailable diturunkan dari Error sehingga tidak dicoba ulang. Uji browser sebelum perubahan ini mencatat 3 Uncaught Error dari provider pembayaran, sesudahnya 0.
- Blok on AttendanceIssue lain yang membungkus ref.watch/read(attendanceRepositoryProvider) (attendance_page bagian aksi, projector_page, session_form) punya pola yang sama. Blok itu hanya terjangkau bila repository tersedia, jadi tidak diubah.
- class_detail_page menampilkan spinner terus bila lecturerProvider gagal. Halaman ini tidak terjangkau di mode backend karena daftar kelas sudah menampilkan pesan belum terhubung. Tidak diubah.
- classes_page dan lecturer_providers tetap tidak lolos dart format secara keseluruhan seperti sebelumnya. Hanya baris unit ini yang disentuh.

Berkas berubah: baru lib/core/errors/{feature_unavailable,error_cause}.dart, lib/shared/widgets/app_states.dart, lib/l10n/{app_id,app_en}.arb dan tiga file hasil gen-l10n (kunci notConnectedTitle, notConnected, loadFailed), provider di lib/features/{academic/providers/academic_providers,classes/providers/lecturer_providers,dashboard/providers/dashboard_provider,elearning/providers/learning_providers,attendance/providers/attendance_providers,finance/providers/payment_providers}.dart, halaman di lib/features/{classes/pages/classes_page,dashboard/pages/lecturer_dashboard,dashboard/pages/student_dashboard,schedule/pages/schedule_page,elearning/pages/elearning_page,attendance/pages/attendance_page,finance/pages/payment_page,admin/pages/admin_page,administration/pages/letter_page,notifications/pages/notification_page}.dart, baru test/not_connected_test.dart, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push. build/web berisi build dengan config lokal (diabaikan Git).

Belum diuji: tampilan bahasa Inggris dan layar lebar di browser (bahasa Inggris diuji lewat widget test), perangkat Android, dan tombol Coba lagi pada galat nyata dari backend (diuji dengan galat buatan). Berikutnya: repository Supabase untuk dashboard dan profil akademik mahasiswa.

## Unit Stage 4 · Repository Supabase notifikasi · 16 Desember 2026

Disetujui pengguna. Repository dashboard dan profil akademik yang semula direncanakan berikutnya sudah dikerjakan di branch stage-4-integration (akademik, KRS, nilai, jadwal, dosen dan admin), jadi unit ini mengambil notifikasi yang tidak bersinggungan. Tujuan: di mode backend, Pusat Notifikasi dan lencana belum dibaca membaca tabel notifications milik pengguna lewat RLS, lalu menandai baca lewat RPC mark_notifications_read. Mode demo tetap memakai store mock.

Batas: tanpa perubahan migrasi, seed, config.json atau Supabase remote. Tanpa Realtime, sehingga data dimuat ulang saat halaman dibuka, lewat tombol muat ulang dan setelah menandai baca. Tidak menambah event server. Tujuan notifikasi yang repository-nya belum ada tetap menampilkan pesan belum terhubung. Tidak menyentuh repository akademik, dosen dan admin.

Kriteria selesai: analyze bersih, semua tes lama lulus, ada tes baru untuk pemetaan baris server, halaman di mode backend dan galat. Tes lokal terhadap stack Supabase dengan dua akun sementara membuktikan isolasi penerima, jumlah belum dibaca, tandai satu, tandai semua dan penolakan menandai milik orang lain. Uji browser menampilkan daftar dan lencana. Akun sementara dihapus lagi.
Hasil: selesai. Sebelum unit ini, ae5766d di-push ke origin/feature/stage4-auth atas persetujuan pengguna. PR dibuat pengguna lewat link. Unit ini dikerjakan di branch feature/stage4-notifications yang dibuat dari ae5766d. NotificationRepository kini async (list, unread, mark, markAll). MockNotificationRepository tetap membaca store demo. SupabaseNotificationRepository (lib/features/notifications/repositories/supabase_notification_repository.dart) membaca notifications milik profil aktif lewat RLS, maksimal 100 terbaru dan hanya event yang dikenal aplikasi. Jumlah belum dibaca memakai count HEAD, dan penanda baca memakai RPC mark_notifications_read. noticeFromRow memetakan baris server ke CampusNotice: status dari payload, waktu lokal dan rute sesuai peran. Kategori atau event yang belum dikenal dilewati. noticeListProvider dan unreadCountProvider (FutureProvider tanpa retry otomatis) menggantikan pembacaan sinkron. Lencana tetap memakai unreadNoticesProvider berupa int. Halaman notifikasi punya loading, galat umum dengan Coba lagi, tombol Muat ulang dan snackbar "Tindakan gagal" bila penandaan gagal. Di mode backend referensi UUID tidak ditampilkan, pemeriksaan referensi store demo dilewati dan pengingat tenggat demo tidak dibuat. Surat tanpa status di payload (baris seed) memakai label Surat Digital dan tidak lagi crash di byName.

Verifikasi: flutter analyze bersih. flutter test 122 lulus dan 7 dilewati (termasuk 2 tes integrasi notifikasi yang hanya berjalan lewat skrip lokal). test/notifications_backend_test.dart (12 tes) mencakup pemetaan baris, event tak dikenal, rute per peran, lencana, tidak ada retry otomatis, daftar tanpa UUID, tandai satu dan semua, membuka notifikasi, galat muat, galat tandai dan bahasa Inggris. Tes lama di admin_stage_test, campus_services_test dan cross_role_integration_test disesuaikan ke antarmuka async. supabase/tests/notifications_local.ps1 lulus 2/2 terhadap stack lokal dengan dua mahasiswa sementara. Tes itu membuktikan isolasi penerima, urutan terbaru, event tak dikenal tidak dihitung, tandai yang sama dua kali, tandai semua, notifikasi mahasiswa lain tidak berubah dan klien tanpa sesi ditolak. Sisa data uji 0 notifikasi, 0 profil dan 0 user Auth. Uji browser memakai build Web release dengan config lokal. Mahasiswa sementara melihat tiga notifikasi dengan jam WIB dan Belum dibaca · 2. Tandai satu menurunkannya ke 1. Membuka notifikasi nilai menandainya dan menuju /grades?ref=.... Setelah reload, Belum dibaca tetap 0. Admin sementara dalam bahasa Inggris hanya melihat Study plan submitted miliknya, lalu diarahkan ke /admin/plans. Konsol tanpa Uncaught Error, hanya galat service worker dari server statis. Akun sementara dihapus, tersisa 6 user, 6 profil dan 3 notifikasi seed.

Temuan:
- NotificationBell hanya ada di beranda mahasiswa dan dosen, dan jumlah belum dibaca admin ada di beranda admin. Ketiganya masih menampilkan pesan belum terhubung di mode backend, jadi lencana belum terlihat di browser. Lencana diuji lewat widget test dan akan terlihat setelah repository dashboard masuk.
- Tujuan notifikasi (surat, KRS, nilai, presensi, pembayaran) masih menampilkan pesan belum terhubung sampai repository-nya tersedia.
- Tanpa Realtime, notifikasi baru muncul saat halaman dibuka atau dimuat ulang. Tabel notifications belum masuk publikasi supabase_realtime, jadi Realtime butuh migrasi.
- Server belum membuat event attendanceOpened, learningPublished, deadline, feedback dan adminAnnouncement. Pengingat tenggat di demo dibuat oleh klien, sedangkan di backend butuh scheduler server.

Berkas berubah: lib/features/notifications/{repositories/notification_repository,providers/campus_services,pages/notification_page}.dart, baru lib/features/notifications/repositories/supabase_notification_repository.dart, lib/l10n/{app_id,app_en}.arb dan tiga file hasil gen-l10n (kunci actionFailed dan refresh), test/{admin_stage_test,campus_services_test,cross_role_integration_test}.dart, baru test/notifications_backend_test.dart, test/integration/supabase_notifications_local_test.dart dan supabase/tests/notifications_local.ps1, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push untuk unit ini. build/web berisi build dengan config lokal (diabaikan Git).

Belum diuji: perangkat Android, Realtime, lebih dari 100 notifikasi dan lencana beranda di mode backend. Berikutnya: commit unit ini atas persetujuan pengguna. Kandidat unit yang tidak bersinggungan dengan stage-4-integration adalah surat digital, presensi, UKT dan e-learning.
## Unit Stage 4 · Repository Supabase surat digital · 16 Desember 2026

Disetujui pengguna. Branch feature/stage4-letters dibuat dari main 7201939 (PR #4 notifikasi sudah di-merge). Tujuan: di mode backend, mahasiswa membuat draf, mengubah, mengajukan dan membatalkan surat, sedangkan admin meninjau, meminta revisi, menyetujui, menolak dan menerbitkan surat simulasi. Data berasal dari letter_requests, letter_status_history dan issued_letters lewat RLS, dan status diubah lewat RPC transition_letter yang sudah ada. Mode demo tetap memakai store mock.

Pemeriksaan skema fisik: klien hanya punya izin SELECT pada letter_requests. Belum ada fungsi untuk membuat atau mengubah pengajuan, dan service role pun tidak boleh mengubah status. Atas persetujuan pengguna, unit ini menambah satu migrasi berisi RPC save_letter: mahasiswa aktif yang punya baris students menyimpan draf baru atau mengubah draf/revisi miliknya, dengan opsi langsung mengajukan lewat change_letter_status yang sudah ada. Draf baru mencatat riwayat draft dan audit. Nomor migrasi dipilih sesudah 20261216000014 milik branch stage-4-integration agar tidak bentrok.

Batas: migrasi hanya dipasang ke Supabase lokal. Tidak ada perubahan seed, config.json atau Supabase remote. Lampiran ditunda atas persetujuan pengguna, jadi tombol lampiran disembunyikan di mode backend. Penomoran resmi, template dan tanda tangan tetap simulasi (SIM/<id> dari server). Tidak menyentuh repository akademik, dosen dan admin milik branch stage-4-integration.

Kriteria selesai: analyze bersih, semua tes lama lulus, ada tes baru untuk pemetaan baris, galat server dan halaman di mode backend. Tes lokal dengan dua mahasiswa dan satu admin sementara membuktikan alur draf, ajukan, tinjau, revisi wajib catatan, ajukan ulang, setujui dan terbitkan, isolasi antar mahasiswa, penolakan transisi tidak sah dan notifikasi surat. Uji browser mahasiswa dan admin terhadap stack lokal lulus. Data uji sementara dihapus lagi.
Hasil: selesai. Migrasi supabase/migrations/20261216190000_letter_drafts.sql menambah campus_private.save_letter dan pembungkus public.save_letter (security invoker, hanya authenticated). Fungsi ini memeriksa mahasiswa, panjang teks 1–500, jenis surat aktif, kepemilikan dan status draft/revision. Jenis surat yang tersimpan tidak bisa diganti. Draf baru mencatat riwayat draft, setiap simpan mencatat audit letter.save, dan opsi submit memanggil change_letter_status yang sudah ada. Migrasi hanya dipasang ke stack lokal lewat supabase migration up. LetterRepository kini async (list, save, transition, document) dan punya attachments serta studentNumber. MockLetterRepository tetap membaca store demo. SupabaseLetterRepository (lib/features/administration/repositories/supabase_letter_repository.dart) membaca letter_requests beserta riwayatnya lewat RLS, maksimal 200 terbaru. Mahasiswa memfilter miliknya, dosen mendapat daftar kosong. Penyimpanan lewat RPC save_letter, perubahan status lewat transition_letter dan nomor dokumen dari issued_letters. Kode galat server dipetakan ke LetterIssue: 42501 menjadi access, 22023 invalid dan 23514 transition. letterFromRow mengurutkan riwayat menurut waktu lalu urutan status, dan menambah langkah dari kolom status bila riwayat kosong atau tertinggal. Jenis atau status yang belum dikenal dilewati. letterListProvider (FutureProvider tanpa retry otomatis) menggantikan pembacaan sinkron di halaman surat dan beranda mahasiswa. Halaman surat punya loading dan galat umum dengan Coba lagi. Setelah setiap perubahan, berhasil atau ditolak, daftar dimuat ulang. NIM diambil dari server sebelum dialog dibuka, tombol lampiran disembunyikan bila repository tidak mendukung lampiran, dan UUID ditampilkan sebagai referensi pendek berupa 8 karakter terakhir.

Verifikasi: flutter analyze bersih. flutter test 133 lulus dan 10 dilewati (termasuk 3 tes integrasi surat yang hanya berjalan lewat skrip lokal). test/letters_backend_test.dart (11 tes) mencakup pemetaan baris, urutan riwayat, status yang tertinggal, jenis tak dikenal, kode galat, referensi pendek, penolakan sebelum memanggil server, daftar, pengajuan tanpa lampiran, penolakan yang memuat ulang daftar, peninjauan admin dan galat muat. Tes surat lama di campus_services_test disesuaikan ke antarmuka async. supabase/tests/letters_local.ps1 lulus 3/3 dengan dua mahasiswa dan satu admin sementara. Tes itu membuktikan alur draf, ubah, ajukan, tinjau, revisi wajib catatan, ajukan ulang, setujui dan terbitkan, delapan langkah riwayat, dokumen SIM/<id>, tujuh notifikasi mahasiswa dan dua notifikasi pengajuan ke admin. Tes juga membuktikan mahasiswa lain tidak bisa melihat atau mengubah, jenis tidak bisa diganti, pengajuan tidak bisa diubah, admin tidak bisa membuat surat, pembatalan draf, jenis tak dikenal ditolak server dan klien tanpa sesi ditolak. Sisa data uji 0 baris. Uji browser memakai build Web release dengan config lokal. Mahasiswa sementara (ID) menyimpan draf, isian kosong ditolak dengan pesan, lalu draf diubah dan diajukan. Admin sementara melihat semua surat, meninjau, menolak tanpa catatan ditolak, lalu menyetujui, menerbitkan dan membuka dokumen simulasi. Sesi admin tetap setelah reload. Mahasiswa melihat empat notifikasi surat, membuka notifikasi Diterbitkan ke /administration?ref=... dengan surat terpilih dan tombol Lihat dokumen. Konsol tanpa Uncaught Error, hanya galat service worker dari server statis. Akun sementara dihapus dan stack kembali ke 6 user, 2 surat seed, 3 notifikasi dan 0 audit.

Temuan:
- Referensi pendek semula memakai 8 karakter pertama UUID. Dua surat seed sama-sama tampil 00000000, jadi diganti menjadi 8 karakter terakhir.
- Pemilihan bahasa EN tidak bertahan setelah reload halaman. Perilaku ini sudah ada sebelum unit ini.
- Notifikasi pengajuan ke admin juga dikirim ke admin seed. Skrip uji menghapusnya lewat entity_id surat sementara.
- Lampiran, penomoran resmi dan tanda tangan masih simulasi atau ditunda. Bucket letter-attachments sudah ada di skema, tetapi save_letter belum menerima attachment_id.
- Beranda mahasiswa di mode backend masih menampilkan pesan belum terhubung (repository dashboard ada di stage-4-integration), jadi kartu surat terakhir di beranda belum terlihat di browser.

Berkas berubah: baru supabase/migrations/20261216190000_letter_drafts.sql, lib/features/administration/{repositories/letter_repository,pages/letter_page}.dart, baru lib/features/administration/repositories/supabase_letter_repository.dart, lib/features/notifications/providers/campus_services.dart, lib/features/dashboard/pages/student_dashboard.dart, test/campus_services_test.dart, baru test/letters_backend_test.dart, test/integration/supabase_letters_local_test.dart dan supabase/tests/letters_local.ps1, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Tidak ada perubahan seed, config.json, Supabase remote, commit atau push untuk unit ini. build/web berisi build dengan config lokal (diabaikan Git).

Belum diuji: perangkat Android, lebih dari 200 surat, migrasi pada Supabase remote dan penggabungan dengan migrasi 20261216000008–14 milik stage-4-integration. Berikutnya: commit unit ini atas persetujuan pengguna. Sebelum migrasi dipasang ke remote, pastikan urutannya setelah migrasi stage-4-integration.
## Unit Stage 4 · Repository Supabase UKT tahap baca · 17 Desember 2026

Disetujui pengguna. Branch feature/stage4-payments dibuat dari main f13c358 (PR #5 surat sudah di-merge). Tujuan: di mode backend, halaman Pembayaran UKT dan tautan UKT di halaman akademik serta beranda membaca tagihan (bills beserta kode semester) dan riwayat transaksi (payments) milik mahasiswa aktif lewat RLS. Mode demo tetap memakai store mock beserta kontrol simulasinya.

Pemeriksaan skema fisik: authenticated hanya punya SELECT pada bills, payments dan semesters. Membuat transaksi dan menyelesaikannya (apply_verified_payment) hanya untuk service role, karena hasil pembayaran harus datang dari gateway, bukan dari klien. Karena itu unit ini hanya tahap baca. Membuat, memeriksa dan membatalkan transaksi lewat fungsi server simulasi menjadi unit berikutnya.

Batas: tanpa migrasi baru, perubahan seed, config.json atau Supabase remote. Di mode backend form bayar, tombol periksa/batal dan kontrol simulasi disembunyikan, dan halaman menyatakan pembayaran online belum terhubung. Transaksi menunggu yang sudah lewat batas waktu ditampilkan kedaluwarsa tanpa mengubah data. Halaman admin UKT tidak disentuh karena bagian admin dikerjakan di branch stage-4-integration.

Kriteria selesai: analyze bersih, semua tes lama lulus, ada tes baru untuk pemetaan baris, galat dan halaman di mode backend. Tes lokal dengan dua mahasiswa sementara membuktikan isolasi tagihan dan transaksi, urutan, status lunas dan kedaluwarsa, serta penolakan klien tanpa sesi. Uji browser terhadap stack lokal lulus. Data uji sementara dihapus lagi.
Hasil: selesai. PaymentRepository kini async (bills, history, start, check, cancel) dan punya transactions. MockPaymentRepository tetap membaca store demo, dengan simulate tetap sinkron untuk kontrol demo. SupabasePaymentRepository (lib/features/finance/repositories/supabase_payment_repository.dart) membaca bills beserta kode semester dan payments milik mahasiswa aktif lewat RLS, masing-masing maksimal 100 terbaru. Filter mahasiswa tetap ditulis walau RLS sudah membatasi. start, check dan cancel melempar FeatureUnavailable karena transaksi butuh fungsi server. billFromRow menyimpan kode semester (sm-5) di semesterId agar label halaman sama dengan demo. paymentFromRow memetakan metode, status dan waktu lokal, menampilkan transaksi menunggu yang lewat batas waktu sebagai kedaluwarsa, dan melewati metode atau status yang belum dikenal. paymentRepositoryProvider memilih mock di demo, Supabase untuk mahasiswa di mode backend, FeatureUnavailable bila backend belum dikonfigurasi dan PaymentIssue.forbidden untuk peran lain, tanpa retry otomatis. paymentSummaryProvider (tagihan) dan paymentHistoryProvider baru berupa FutureProvider tanpa retry otomatis. Halaman UKT punya loading dan galat umum dengan Coba lagi. Di mode backend, subjudul menyatakan pembayaran online belum terhubung (kunci l10n payServer), sedangkan form bayar, hitung mundur, tombol periksa/batal dan kontrol simulasi disembunyikan. Riwayat menampilkan semester tagihan, bukan ID tagihan. Timer hitung mundur demo memuat ulang riwayat saat transaksi habis waktu. TuitionLink membaca tagihan dari provider yang sama dan tersembunyi saat loading atau galat.

Verifikasi: flutter analyze bersih. flutter test 144 lulus dan 14 dilewati (termasuk 4 tes integrasi UKT yang hanya berjalan lewat skrip lokal). test/payments_backend_test.dart (11 tes) mencakup pemetaan tagihan dan transaksi, kedaluwarsa, baris tak dikenal, repository hanya-baca, halaman tanpa kontrol bayar, label semester, TuitionLink, galat muat dengan Coba lagi dan bahasa Inggris. Tes pembayaran lama (payment_test, payment_receipt_test, admin_stage_test, campus_services_test, cross_role_integration_test) disesuaikan ke antarmuka async. supabase/tests/payments_local.ps1 lulus 4/4 dengan dua mahasiswa sementara. Tes itu membuktikan urutan tagihan dan riwayat, status lunas, gagal, berhasil dan kedaluwarsa, isolasi antar mahasiswa termasuk saat meminta ID mahasiswa lain, penolakan update tagihan dan apply_verified_payment dari klien, serta klien tanpa sesi ditolak. Sisa data uji 0 baris. Uji browser memakai build Web release dengan config lokal. Mahasiswa sementara melihat tagihan Semester 6 Lunas dan Semester 5 Belum lunas tanpa tombol Bayar, riwayat Kedaluwarsa, Gagal dan Berhasil dengan jam WIB, detail transaksi berisi semester dan bukti pembayaran, lalu label bahasa Inggris setelah bahasa diganti. Semua permintaan bills dan payments berstatus 200. Akun sementara dihapus dan stack kembali ke 6 user, 2 tagihan, 1 transaksi dan 3 notifikasi.

Temuan:
- Transaksi menunggu yang lewat batas waktu tetap pending di database sampai server mencatat hasilnya. Aplikasi hanya menampilkannya kedaluwarsa. Pencatatan butuh fungsi server atau scheduler.
- TuitionLink ada di halaman akademik dan beranda mahasiswa. Keduanya masih menampilkan pesan belum terhubung di mode backend (bagian stage-4-integration), jadi tautan UKT diuji lewat widget test.
- Label Semester 5 berasal dari kode semester seed (sm-5). Format kode semester resmi kampus belum ditetapkan.

Berkas berubah: lib/features/finance/{repositories/payment_repository,providers/payment_providers,pages/payment_page}.dart, baru lib/features/finance/repositories/supabase_payment_repository.dart, lib/l10n/{app_id,app_en}.arb dan tiga file hasil gen-l10n (kunci payServer), test/{payment_test,payment_receipt_test,admin_stage_test,campus_services_test,cross_role_integration_test}.dart, baru test/payments_backend_test.dart, test/integration/supabase_payments_local_test.dart dan supabase/tests/payments_local.ps1, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Tidak ada perubahan migrasi, seed, config.json, Supabase remote, commit atau push untuk unit ini.

Belum diuji: perangkat Android dan lebih dari 100 tagihan atau transaksi. Berikutnya: commit unit ini atas persetujuan pengguna, lalu UKT tahap transaksi lewat fungsi server simulasi (Edge Function) yang membuat, memeriksa dan membatalkan transaksi tanpa memberi klien izin menulis.

Checkpoint integrasi PR 3-6. HEAD/ORIG_HEAD 120522d, MERGE_HEAD f79cdbe, base 10355a5. Unit: selesaikan enam konflik, injeksi client dan rute, pertahankan 001-014, uji migrasi surat dan regresi lokal. Stage 4C/4D di luar scope.


## Integrasi PR #3-#6

Checkpoint pengujian: 148 tes reguler lulus, 16 opt-in. Native incremental menerapkan migrasi save_letter. Notifications 2/2, surat 3/3, UKT 4/4, dan Stage 4A/4B lulus. Docker sempat belum siap; jalankan layanan dan Edge campus-accounts dahulu. Reset fixture lokal untuk regresi fondasi sedang berjalan. Chrome dan build menyusul.

Checkpoint verifikasi: 15 migrasi lulus incremental dan dari database fixture kosong. Katalog 43 tabel RLS, 42 policy, 36 fungsi, 6 trigger dan 6 bucket privat. Runner HTTP/SQL, Storage dan contention lulus. Chrome headless membuktikan tiga rute baru memakai API lokal, reload, guard dan pemulihan koneksi. Bundle Web public-only. Kedua Web lulus; APK debug sedang berjalan. Nol unmerged path dan 60 path staged sementara.

Checkpoint akhir: empat build debug lulus, Web dan Android untuk demo dan Supabase lokal. APK lokal memakai 127.0.0.1:54321. Pemindaian bundle Web dan kedua APK tidak menemukan nilai secret lokal. Android fisik dan klik manual penuh masih pending. Merge tetap berlangsung dan siap commit setelah persetujuan. Stage 4C/4D menunggu persetujuan.

## Unit Stage 4 · E-Learning Supabase · 17 Desember 2026

Disetujui pengguna. Branch feature/stage4-elearning dibuat dari origin/main f79cdbe (PR #6 UKT tahap baca sudah masuk). Unit ini berjalan paralel dengan unit Presensi dan UKT transaksi di worktree terpisah. Ketiganya memakai stack Supabase lokal bersama kampusone-local.

Tujuan: di mode backend, dosen pengampu menyimpan, menerbitkan dan menghapus materi (teks, dokumen, tautan, video), tugas dan pengumuman kelas pada pertemuan 1–16, dengan file nyata. Mahasiswa peserta membaca item yang sudah terbit, mengunduh lampiran, menandai materi sudah dipelajari, lalu mengumpulkan dan merevisi tugas. Dosen memberi nilai dan feedback, dan feedback hanya terlihat oleh pemiliknya. File disimpan di bucket campus-materials, campus-assignments dan campus-submissions lewat policy Storage per path. File didaftarkan ke attachment_objects lewat RPC dan diunduh lewat signed URL berumur pendek. Mode demo tetap memakai store mock tanpa perubahan perilaku.

Batas: migrasi baru supabase/migrations/20261217110000_learning_workflows.sql hanya dipasang ke stack lokal lewat psql di kontainer dan dicatat di supabase_migrations.schema_migrations, tanpa db reset. Policy campus_objects_backend_only tetap berlaku untuk bucket avatar, surat dan dokumen terbit. Tanpa Edge Function, perubahan seed, config.json atau Supabase remote. Unit ini tidak menyentuh lib/features/classes, akademik, jadwal, nilai, admin maupun repository dashboard. Akun uji sementara berawalan lrn-<tag>- di kampusone.invalid dan dihapus lagi beserta objek Storage-nya. Uji browser memakai port 8612. Tanpa commit, push atau merge.

Kriteria selesai:
- flutter analyze bersih.
- flutter test lulus semua (baseline 144 lulus, 14 dilewati). Tes baru mencakup pemetaan baris dan galat, provider, serta halaman mode backend: dosen menerbitkan materi berkas, mahasiswa mengunduh dan mengirim tugas, dosen menilai, feedback terlihat, galat muat dengan Coba lagi, dan bahasa Inggris.
- supabase/tests/learning_local.ps1 lulus terhadap stack lokal dengan dua dosen dan dua mahasiswa sementara. Tes membuktikan policy Storage: unggah ke folder mahasiswa lain atau bucket materi ditolak, baca pengumpulan orang lain atau materi draf ditolak, dan dosen kelas lain ditolak. Tes juga membuktikan alur: draf tersembunyi lalu terlihat setelah terbit, progres tercatat, pengumpulan sebelum tenggat, revisi sebelum dinilai, terkunci setelah dinilai, lewat tenggat ditolak, feedback hanya untuk pemiliknya, dan klien tanpa sesi ditolak. Sisa data 0, termasuk objek Storage.
- Uji browser ID/EN: dosen menerbitkan materi berkas dan tugas, mahasiswa mengunduh materi dan mengunggah pengumpulan, dosen menilai dengan feedback, mahasiswa melihat hasilnya. Data sementara dihapus lagi.

Checkpoint 1 · migrasi terpasang. Berkas baru supabase/migrations/20261217110000_learning_workflows.sql dipasang ke stack lokal lewat psql (ON_ERROR_STOP) dan versi 20261217110000 learning_workflows dicatat di supabase_migrations.schema_migrations. Isinya: policy campus_objects_backend_only kini hanya menutup campus-avatars, campus-letter-input dan campus-issued; allowed_mime_types tiga bucket e-learning diisi daftar dokumen, gambar, zip dan mp4 tanpa HTML/SVG; helper path campus_private.learning_object_class/owner; policy Storage learning_objects_read, learning_objects_upload dan learning_objects_remove (tanpa policy update); SELECT attachment_objects untuk authenticated lewat policy attachment_objects_learning_read; RPC register_learning_file, save_learning_item, delete_learning_item, mark_learning_material, submit_assignment, grade_submission dan discard_learning_file (fungsi campus_private security definer plus pembungkus public security invoker, hanya untuk authenticated). Uji SQL dalam transaksi yang di-rollback sebagai dosen 004/005 dan mahasiswa 001/002 seed lulus 25/25: draf tersembunyi, terbit dan notifikasi, progres, hapus item terpakai ditolak, dosen kelas lain ditolak, unggah ke bucket tugas atau folder mahasiswa lain ditolak RLS, kirim, revisi melepas berkas lama, mahasiswa lain tidak bisa membaca, nilai di atas maksimum ditolak, maksimum di bawah nilai ditolak, feedback dan notifikasinya, terkunci setelah dinilai, discard dan HTML ditolak. Unit Presensi juga sudah memasang 20261217100000 di stack yang sama. Berikutnya: repository Flutter.

Hasil akhir unit. Status: selesai dan terverifikasi di stack lokal, belum di-commit.

Berkas diubah: lib/features/elearning/models/learning.dart, repositories/learning_repository.dart, providers/learning_providers.dart, pages/elearning_page.dart, pages/learning_editor.dart; lib/features/dashboard/pages/student_dashboard.dart dan lecturer_dashboard.dart; lib/features/notifications/repositories/supabase_notification_repository.dart (isi notifikasi e-learning dari payload.title); lib/l10n/app_id.arb, app_en.arb dan berkas hasil gen-l10n; lib/shared/mock/mock_database.dart; test/learning_test.dart, test/cross_role_integration_test.dart, test/notifications_backend_test.dart. Berkas baru: supabase/migrations/20261217110000_learning_workflows.sql, lib/features/elearning/repositories/supabase_learning_repository.dart, lib/features/elearning/services/supabase_learning_storage.dart, test/learning_backend_test.dart, test/integration/supabase_learning_local_test.dart, supabase/tests/learning_local.ps1.

Verifikasi: flutter analyze --no-pub bersih. flutter test --no-pub 170 lulus dan 19 dilewati (baseline 144/14; 25 tes baru di learning_backend_test, 1 tes pemetaan notifikasi, 5 tes integrasi yang hanya berjalan lewat skrip). supabase/tests/learning_local.ps1 lulus 5/5 dengan dua dosen dan dua mahasiswa lrn-<tag>- serta dua kelas sementara. Tes itu membuktikan pembagian kelas, draf tersembunyi beserta berkasnya, unduhan lewat signed URL, progres, penolakan Storage (403 path atau kelas salah, 415 HTML/SVG, 413 lebih dari 10 MiB, tidak bisa menimpa), berkas terdaftar tidak bisa dihapus langsung, kirim, revisi, nilai, kunci setelah dinilai, privasi feedback antar mahasiswa, isi notifikasi dari judul, tenggat dicek server meski jam klien mundur, kelas lain dan klien tanpa sesi ditolak. Sisa 0 baris dan 0 objek Storage. Uji SQL rollback migrasi 25/25.

Uji browser (build Web release dengan config lokal, port 8612). Putaran pertama: dosen sementara membuat materi Dokumen dengan Modul Uji.pdf lewat file_upload dan tugas lewat editor, keduanya Tersimpan. Putaran kedua dengan akun baru (materi dan tugas diterbitkan lewat RPC yang sama): mahasiswa membuka materi, Unduh berkas menghasilkan signed URL campus-materials yang mengembalikan 200 dan PDF 396 B (window.open ditahan agar berkas tidak tersimpan ke disk), menandai Sudah dipelajari, lalu mengumpulkan Jawaban Uji.pdf lewat file_upload hingga Dikumpulkan. Dosen melihat 1/1, mengunduh pengumpulan (200, 398 B) dan memberi nilai 88 dengan feedback, status Dinilai. Mahasiswa dalam bahasa Inggris melihat notifikasi Assignment feedback available dan Class activity published dengan judul item, lalu halaman Assignment menampilkan Graded, Score 88 / 100 dan feedback tanpa tombol ubah. Semua permintaan e-learning berstatus 200/204; dua galat konsol berasal dari sesi tersimpan akun browser sebelumnya yang sudah dihapus. Data browser dihapus: 0 akun lrn-, 0 objek Storage, stack kembali ke 6 user dan 6 profil. Server statis dihentikan dan .claude/launch.json sementara dihapus.

Belum diuji: pengumuman kelas, materi tautan atau video dan berkas lampiran tugas di browser (tercakup tes widget dan integrasi), layar sempit, perangkat Android, unduhan nyata ke disk, serta pembersihan otomatis objek yang gagal dihapus klien. Catatan uji browser: aktifkan semantics lewat flt-semantics-placeholder, klik bidang teks lagi bila fokus belum pindah, dan tahan HTMLInputElement.click untuk input file lalu pakai file_upload.

Tindak lanjut: pembersihan objek Storage yang tertinggal di sisi server; migrasi perlu dipasang ke Supabase remote setelah disetujui. Tanpa commit, push atau perubahan remote.

Checkpoint integrasi origin/main (PR #7) · 17 Desember 2026. Unit sudah di-commit sebagai 5ebf74d. origin/main 17fabc3 digabung lokal atas persetujuan pengguna (commit merge fcdf02e, tanpa push). Konflik hanya di CHANGELOG, DECISIONS, HANDOFF dan PROJECT_PROGRESS; kedua sisi dipertahankan dan bagian unit ini menjadi bagian tersendiri. ARB tergabung otomatis dan flutter gen-l10n tidak mengubah apa pun.

Perbaikan sesudah merge: '/elearning' masuk allowlist mode backend di lib/core/router/app_router.dart, sehingga rute tidak lagi tampil sebagai NotConnectedView. learningRepositoryProvider kini membaca client dari supabaseClientProvider (null berarti FeatureUnavailable) dan tidak lagi memakai Supabase.instance.client atau authMode; layanan Storage memakai client yang sama. Rute notifikasi e-learning tetap /elearning, jadi tidak menautkan ke rute tertutup. supabase/tests/learning_local.ps1 memakai CLI supabase di PATH bila ada dan npx.cmd --no-install supabase bila tidak, serta mengikuti pola $root dan KAMPUSONE_TEST_FLUTTER dari main. Skrip uji lain tidak diubah. Tes baru: provider memakai client yang disuntikkan hanya untuk mahasiswa dan dosen, serta rute /elearning mode backend membuka ElearningPage untuk kedua peran.

Verifikasi integrasi: flutter analyze bersih. flutter test 177 lulus, 21 dilewati. learning_local.ps1 lulus 5/5 dengan sisa 0 baris dan 0 objek Storage. Uji browser dilakukan di build profile port 8612 (dipastikan memuat main.dart.js profile 12.988.788 byte dari service worker) dengan dosen dan mahasiswa lrn- sementara. Dosen membuat materi Dokumen dengan PDF lewat editor dan tugas lewat editor. Mahasiswa mengunduh materi (signed URL 200, PDF 396 B), menandai sudah dipelajari, lalu mengumpulkan PDF. Dosen mengunduh pengumpulan (200, 398 B) dan memberi nilai beserta feedback. Mahasiswa melihat Dinilai, nilai dan feedback tanpa tombol ubah. Putaran itu berjalan dalam bahasa Indonesia. Label EN (Material, Download file, Submit assignment, Studied) dilihat pada putaran sebelumnya di port yang sama, tetapi muatan halaman itu mungkin masih memakai build lama dari cache service worker, jadi EN pada build profile belum terbukti. Semua permintaan e-learning berstatus 200/204. Sisa data 0 (akun lrn-, baris, objek Storage); stack kembali ke 6 user dan 6 profil.

Catatan main (tidak diperbaiki sesuai arahan): migrasi 20261216000008–14 belum terpasang di DB lokal bersama. Akibatnya beranda backend dosen tampil Belum terhubung, beranda mahasiswa terus menampilkan indikator muat, dan kueri akademik class_enrollments (reserved_seats dan embed students) mendapat 400. KRS mahasiswa tampil Not connected yet. Uncaught Error di konsol berasal dari muatan halaman sebelumnya dengan build lama di cache service worker, bukan dari build profile.

## Unit Stage 4 · UKT tahap transaksi · 17 Desember 2026

Disetujui pengguna. Branch feature/stage4-payments-txn dipotong dari feature/stage4-payments 10001cc, yang isinya identik dengan origin/main f79cdbe setelah PR #6. Unit ini berjalan paralel dengan presensi dan e-learning di worktree lain. Ketiganya berbagi stack Supabase lokal kampusone-local.

Tujuan: di mode backend, mahasiswa aktif memulai, memeriksa dan membatalkan transaksi UKT (VA atau QRIS) lewat Edge Function baru payments yang memegang service role. Fungsi mengambil pengguna dari JWT, memastikan profilnya mahasiswa aktif dan tagihannya milik dia, lalu mengambil nominal dari tagihan. Kunci idempotensi checkout_key dikirim klien. Transaksi pending yang masih hidup dipakai ulang dan tagihan lunas ditolak. Transaksi baru mendapat expires_at 15 menit dan gateway_reference simulasi yang unik. check mencatat transaksi pending yang lewat batas sebagai expired, sedangkan cancel mencatat cancelled. Keduanya lewat apply_verified_payment. simulate (success atau failed) hanya diterima bila env PAYMENT_SANDBOX=true, selain itu ditolak 403. Setiap respons menyebut apakah sandbox aktif. Di Flutter, SupabasePaymentRepository memanggil fungsi lewat functions.invoke dan transactions menjadi true. Galat HTTP dipetakan ke PaymentIssue tanpa isi pesan backend. Halaman UKT di mode backend kembali menampilkan form bayar, hitung mundur dari expires_at server, serta tombol periksa dan batal. Tombol simulasi sandbox berlabel jelas dan hanya muncul bila server menyatakan sandbox aktif. Mode demo tidak berubah.

Batas: klien tetap tanpa hak tulis pada bills dan payments. Fungsi memakai grant service role yang sudah ada, yaitu insert kolom tertentu pada payments dan apply_verified_payment. Migrasi baru hanya bila ternyata dibutuhkan, dengan timestamp 20261217120000, dipasang lewat psql di kontainer dan dicatat di schema_migrations. Tanpa perubahan supabase/config.toml, seed, config.json atau Supabase remote. Tanpa db reset, supabase stop atau menghentikan kontainer stack. Edge runtime lokal dilayani dari worktree ini lewat supabase functions serve. Berkas env-nya hanya berisi flag sandbox dan berada di path yang diabaikan Git. Halaman admin UKT (lib/features/admin) dan area milik stage-4-integration tidak disentuh. Webhook gateway nyata, rekonsiliasi terjadwal dan cicilan di luar unit. Tanpa commit, push atau merge.

Kriteria selesai:
- flutter analyze bersih. Semua tes lulus (baseline 144 lulus, 14 dilewati).
- Tes baru mencakup pemetaan respons dan galat fungsi, repository dengan klien HTTP palsu, dan halaman mode backend. Halaman diuji untuk bayar, pending dengan hitung mundur, sandbox berhasil/gagal yang hanya tampil bila diizinkan, batal, kedaluwarsa dan bahasa Inggris.
- supabase/tests/payments_txn_local.ps1 menjalankan test/integration/supabase_payments_txn_local_test.dart dengan dua mahasiswa sementara berawalan paytx-<tag>- di kampusone.invalid. Tes membuktikan nominal dari tagihan, idempotensi checkout_key, pemakaian ulang pending, penolakan tagihan mahasiswa lain, pembatalan dan kedaluwarsa yang dicatat server. Tes juga membuktikan sandbox berhasil mengisi paid_at dan membuat notifikasi payment, sandbox gagal tercatat, tagihan lunas menolak checkout baru, tulis langsung dari klien ditolak dan panggilan tanpa sesi ditolak. Bila memungkinkan, simulate ditolak saat flag mati. Sisa data uji 0.
- Uji browser ID/EN di port 8613: alur VA sampai Lunas dan bukti bayar, alur QRIS sampai batal, lalu label bahasa Inggris.
- Proses serve milik sesi ini dihentikan di akhir dan status edge runtime dicatat.

Hasil: selesai. Edge Function baru supabase/functions/payments/index.ts menerima POST dengan action info, start, check, cancel atau simulate. JWT wajib (verify_jwt bawaan, config.toml tidak diubah). Fungsi memastikan sesi lewat Auth /auth/v1/user, lalu menuntut profil student yang aktif beserta baris students. Kunci service role hanya ada di runtime fungsi. Fungsi menulis hanya lewat grant migrasi 20261216000005, yaitu insert kolom tertentu pada payments dan apply_verified_payment untuk setiap hasil final. Tidak ada migrasi baru, dan timestamp cadangan 20261217120000 tidak dipakai.
- start mengambil jumlah dari tagihan dan mengabaikan jumlah di permintaan. checkout_key dari klien (UUID v4 per checkout) membuat permintaan ulang mengembalikan transaksi yang sama (200). Kunci yang sama untuk tagihan atau metode lain ditolak 409 idempotency_conflict. Transaksi menunggu yang masih hidup dipakai ulang (200) dan tagihan lunas ditolak 409 bill_paid. Transaksi baru (201) berlaku 15 menit dengan gateway_reference unik berbentuk SIM-VA- atau SIM-QRIS- diikuti 20 digit.
- check mencatat transaksi menunggu yang lewat expires_at sebagai expired lewat apply_verified_payment (kunci event expire:<id>). start, cancel dan simulate melakukan hal yang sama sebelum bertindak.
- cancel mencatat transaksi menunggu yang belum lewat batas waktu sebagai cancelled (cancel:<id>). Transaksi yang sudah lewat batas dicatat expired lalu ditolak 409 payment_expired.
- simulate mencatat success atau failed (sandbox:<id>:<hasil>) hanya bila env PAYMENT_SANDBOX=true. Tanpa itu jawabannya 403 sandbox_disabled.
- Tagihan atau transaksi mahasiswa lain dijawab 404 not_found tanpa membuka keberadaannya. Setiap balasan memuat flag sandbox. Galat hanya berupa kode stabil, tidak pernah teks database.

Sisi Flutter: SupabasePaymentRepository memanggil fungsi lewat functions.invoke untuk start, check, cancel, settle (simulate) dan sandbox (info), dengan transactions true. Hanya start yang dikirim ulang, sekali dan dengan kunci yang sama, bila permintaan tidak mendapat balasan. Galat HTTP dipetakan ke PaymentIssue (forbidden, paid, invalidTransition, expired, sandboxOff, unavailable) tanpa teks backend. paymentSandboxProvider baru membaca flag sandbox dari server. Di mode backend, halaman UKT kembali menampilkan form bayar, referensi gateway, hitung mundur dari expires_at server, serta tombol Periksa status dan Batalkan transaksi. Catatan sandbox dan tombol Sandbox: bayar berhasil/gagal hanya muncul bila server menyatakan sandbox aktif. Bila hitung mundur habis, atau halaman dibuka dengan transaksi yang sudah lewat batas, halaman meminta server mencatatnya. Mode demo tetap sama: settle memanggil simulate mock. Halaman admin UKT tidak disentuh. Tujuh kunci l10n baru ditempatkan setelah payServer di app_id.arb dan app_en.arb, lalu flutter gen-l10n dijalankan.

Menjalankan fungsi lokal: dari root worktree, `supabase functions serve --env-file supabase/functions/.env.local`. Berkas itu di-ignore Git (pola .env.*) dan hanya berisi PAYMENT_SANDBOX=true. supabase/functions/.env.sandbox-off, juga di-ignore, hanya berisi PAYMENT_SANDBOX=false untuk uji penolakan dengan `payments_txn_local.ps1 -Sandbox off`.

Verifikasi:
- flutter analyze bersih. flutter test 163 lulus dan 22 dilewati (baseline 144 dan 14; 8 tes integrasi baru hanya berjalan lewat skrip). dart format dan git diff --check bersih.
- test/payments_txn_test.dart (19 tes) mencakup pemetaan status dan kode galat, referensi, checkout_key dan repository dengan klien HTTP palsu. Untuk repository diuji isi permintaan tanpa jumlah, kirim ulang start dengan kunci sama, check yang tidak dikirim ulang, validasi settle, balasan tak terbaca dan sandbox_disabled. Untuk halaman mode backend diuji bayar, pending dengan hitung mundur 15:00 lalu 13:59, periksa, sandbox berhasil sampai Lunas dan bukti, sandbox gagal, tanpa kontrol sandbox bila server mematikannya, QRIS batal dengan konfirmasi, kedaluwarsa dicatat lewat check, snackbar galat dan bahasa Inggris. test/payments_backend_test.dart disesuaikan karena repository server kini bertransaksi lewat fungsi.
- supabase/tests/payments_txn_local.ps1 dengan sandbox aktif: 7 lulus, 1 dilewati (kasus sandbox mati), 8 transaksi dibuat lalu dihapus, sisa 0. Dengan -Sandbox off dan serve memakai .env.sandbox-off: 7 lulus, 1 dilewati, 7 transaksi, sisa 0. Skrip memakai tiga mahasiswa sementara paytx-<tag>-a/b/c@kampusone.invalid (c nonaktif) dan menolak API selain 127.0.0.1. Password acaknya tidak dicetak.
- Tes integrasi membuktikan:
  - jumlah diambil dari tagihan (jumlah palsu 1 diabaikan);
  - idempotensi checkout_key, termasuk 409 untuk metode lain, dan pakai ulang transaksi menunggu;
  - tagihan dan transaksi mahasiswa lain ditolak;
  - batal dan batal ulang;
  - kedaluwarsa dicatat server lewat check, start dan cancel;
  - sandbox berhasil mengisi paid_at dan membuat satu notifikasi payment, sedangkan sandbox gagal tetap tercatat;
  - tagihan lunas menolak checkout baru dan transisi lain ditolak;
  - insert/update langsung dan apply_verified_payment dari klien ditolak;
  - panggilan tanpa sesi ditolak 401, mahasiswa nonaktif ditolak 403, dan simulate ditolak 403 saat sandbox mati.
- Uji browser di http://127.0.0.1:8613 memakai build Web release dengan config.json lokal. Server statis berjalan lewat .claude/launch.json sementara yang sudah dihapus lagi.
  - Alur VA: mahasiswa sementara paytx-<tag>-web membayar Semester 5. Referensi SIM-VA-... tampil, hitung mundur 14:57 berjalan, dan Periksa status tetap menunggu. Sandbox: bayar berhasil menjadikan tagihan Lunas dengan bukti pembayaran.
  - Alur QRIS: Semester 6 dibayar lewat QRIS lalu dibatalkan, dan form bayar muncul lagi.
  - Setelah bahasa diganti ke English, label pending dan sandbox serta status Cancelled, Successful dan Failed tampil dalam bahasa Inggris. Sandbox gagal tercatat Failed.
  - Tata letak 375 px tidak terpotong. Halaman Notifications menampilkan tiga notifikasi Payment status updated, dan console tanpa galat.
  - Data uji dihapus (4 transaksi, sisa 0). Stack kembali ke 2 tagihan, 1 transaksi, 6 profil dan 0 akun paytx-.

Status edge runtime: proses supabase functions serve milik sesi ini (PID 27496, 20824 dan 11944, berurutan) sudah dihentikan. Kontainer supabase_edge_runtime_kampusone-local (edge-runtime v1.81.0) tetap berjalan sejak 2026-12-17 03:31:06Z. Kontainer itu masih melayani payments dari worktree ini dengan PAYMENT_SANDBOX=true, karena CLI tidak membuang kontainernya saat prosesnya dihentikan. Sebelum unit ini, kontainer tidak melayani fungsi apa pun. Kontainer tidak dihentikan karena aturan bersama melarang menghentikan kontainer stack. Serve berikutnya dari worktree mana pun akan menggantinya. Mengembalikannya ke keadaan awal butuh restart stack atas keputusan pengguna. Bila worktree ini dihapus, fungsi ikut hilang dari kontainer.

Temuan:
- Kontainer edge runtime tetap melayani payments dengan sandbox aktif setelah proses serve dihentikan (lihat status di atas).
- Tanpa sesi, gateway meneruskan publishable key ke fungsi, dan fungsi menolak dengan 401 unauthorized. Balasan itu tetap memuat flag sandbox sesuai syarat setiap respons, jadi flag terlihat tanpa login.
- Kedaluwarsa dicatat saat ada start, check, cancel, simulate atau saat halaman melihatnya. Transaksi yang tidak pernah dibuka tetap pending di database sampai saat itu. Rekonsiliasi penuh butuh scheduler atau webhook gateway sungguhan.
- RLS menyembunyikan semua data dari profil nonaktif (campus_private.actor()). Ini sejalan dengan syarat mahasiswa aktif di fungsi.
- Label bahasa Inggris lama untuk metode dan konfirmasi masih memakai kata demo (Demo virtual account, Create a demo transaction?), sedangkan versi Indonesia memakai simulasi. Label ini tidak diubah di unit ini.

Berkas berubah: lib/features/finance/{models/payment,pages/payment_page,providers/payment_providers,repositories/payment_repository,repositories/supabase_payment_repository}.dart, lib/l10n/{app_id,app_en}.arb dan tiga file hasil gen-l10n, serta test/payments_backend_test.dart. Berkas baru: supabase/functions/payments/index.ts, supabase/tests/payments_txn_local.ps1, test/payments_txn_test.dart dan test/integration/supabase_payments_txn_local_test.dart. Dokumen yang diperbarui: docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Berkas lokal yang di-ignore Git: supabase/functions/.env.local dan .env.sandbox-off. Tidak ada perubahan migrasi, seed, config.toml, config.json atau Supabase remote, dan tidak ada commit maupun push.

Belum diuji:
- perangkat Android;
- gateway sungguhan dan webhook bertanda tangan;
- dua start bersamaan dengan kunci berbeda (dilindungi indeks unik payments_one_live_or_paid dan jalur 23505, tetapi belum diuji serentak);
- deploy fungsi ke Supabase remote;
- hitung mundur yang benar-benar habis di browser (diuji lewat widget test dan tes integrasi);
- tombol sandbox yang tersembunyi di browser saat sandbox mati (diuji lewat widget test dan tes integrasi).

Berikutnya: tinjau dan commit unit ini atas persetujuan pengguna, lalu putuskan nasib kontainer edge runtime dan rencana gateway sungguhan.

### Checkpoint integrasi main (PR #7) · 17 Desember 2026

Disetujui pengguna lewat sesi induk: origin/main 17fabc3 (PR #7) digabung secara lokal tanpa push. Unit ini sudah di-commit sebagai c0ed748.

Tujuan: branch ini memuat main terbaru tanpa mengubah perilaku transaksi UKT. Provider dan repository transaksi mengambil client dari supabaseClientProvider. Rute /finance tetap terbuka di mode backend. payments_txn_local.ps1 bisa berjalan dengan Supabase CLI dari PATH. Label bahasa Inggris UKT tidak lagi memakai kata demo.

Batas: konflik diselesaikan dengan bagian main utuh, lalu bagian unit ini sesudahnya. Skrip uji milik main, termasuk payments_local.ps1, tidak diubah. Migrasi main 20261216000008-14 tidak dipasang ke DB lokal bersama. Edge runtime yang sedang berjalan dibiarkan. Tanpa perubahan config.json, config.toml, seed atau Supabase remote. Tanpa push. Commit merge dan commit perbaikan tanpa baris Co-Authored-By.

Kriteria selesai: flutter analyze bersih, flutter test lulus, payments_txn_local.ps1 dengan sandbox aktif lulus dengan sisa data 0, uji browser ID/EN di port 8613 dengan build profile (VA sampai berhasil, QRIS sampai batal), lalu satu commit perbaikan terpisah.

Hasil:
- Merge 0f87540 berinduk c0ed748 dan 17fabc3. Konflik hanya di CHANGELOG, DECISIONS, HANDOFF dan PROJECT_PROGRESS, dan diselesaikan dengan bagian main utuh, lalu bagian unit ini. Di PROJECT_PROGRESS, butir unit ini kini punya judul sendiri. ARB tergabung otomatis, dan flutter gen-l10n menghasilkan berkas yang sama.
- Client: payment_providers.dart hasil merge memakai supabaseClientProvider dari main. Tidak ada lagi Supabase.instance di lib maupun test. SupabasePaymentRepository memanggil functions.invoke lewat client yang disuntikkan. Tes baru di test/payments_txn_test.dart membuktikan provider memberi SupabasePaymentRepository yang memanggil /functions/v1/payments lewat client itu.
- Rute: /finance ada di allowlist backend app_router.dart. Mahasiswa mendapat PaymentPage, peran lain mendapat NotConnectedView.
- Skrip: payments_txn_local.ps1 memakai supabase dari PATH (di mesin ini shim scoop) dan baru memakai npx.cmd --no-install supabase bila tidak ada. $root dan KAMPUSONE_TEST_FLUTTER mengikuti pola main, dan baris yang menimpa PATH dari registri dihapus seperti di main. Skrip milik main tidak diubah.
- Label: payVa, payQris, payConfirm dan payReceipt bahasa Inggris kini Simulated virtual account, Simulated QRIS, Create a simulated transaction? dan Simulated payment receipt. payDemo, payVaHelp dan payQrHelp tidak diubah karena hanya tampil di mode demo, dan versi Indonesianya juga menyebut demo. Tes bahasa Inggris kini memeriksa label baru dan memastikan halaman mode backend tidak memuat teks demo.

Verifikasi:
- flutter analyze bersih. flutter test 168 lulus dan 24 dilewati, yaitu 148 dan 16 dari main ditambah 20 tes unit dan 8 tes integrasi unit ini. Berkas unit ini bersih menurut dart format. Lima berkas milik main (classes_page, grades_page, campus_services, krs_rules dan widget_test) belum rapi menurut dart format dan tidak diubah.
- payments_txn_local.ps1 dengan sandbox aktif: 7 lulus, 1 dilewati, 8 transaksi dibuat lalu dihapus, sisa 0. Saat supabase dihapus dari PATH, skrip mencoba npx lalu berhenti sebelum membuat data, karena CLI lewat npx tidak terpasang di proyek ini.
- Build web profile dengan config.json lokal berhasil (exit 0). Bundle memuat API 127.0.0.1:54321 dan tidak memuat string service_role.
- Uji browser di http://localhost:8613 memakai build web profile dengan config.json lokal. Auto mode menolak sesi ini membaca password acak akun uji, jadi pengguna login sendiri di panel browser dengan akun sementara paytx-<tag>-web.
  - Alur VA: Semester 5 dibayar lewat Virtual Account simulasi. Referensi SIM-VA tampil dengan hitung mundur 14:55, dan Periksa status tetap menunggu. Sandbox: bayar berhasil menjadikan tagihan Lunas dengan Bukti pembayaran simulasi.
  - Alur QRIS: Semester 6 dibayar lewat QRIS simulasi, lalu dibatalkan setelah konfirmasi. Riwayat menulis Dibatalkan, dan form bayar muncul lagi.
  - English: subjudul server, Simulated virtual account, Create a simulated transaction?, label menunggu dan sandbox, Simulated QRIS, Simulated payment receipt, serta status Successful, Cancelled dan Failed tampil benar. Sandbox gagal tercatat Failed.
  - Notifications menampilkan tiga notifikasi Payment status updated. Ketujuh panggilan fungsi berstatus 201 atau 200, dan permintaan bills serta payments berstatus 200. Galat konsol hanya berasal dari dua percobaan login awal (400) dan query class_enrollments di beranda backend (400).
  - Pengguna logout. Akun beserta datanya dihapus (3 transaksi, sisa 0), server statis dihentikan, port 8613 dilepas dan launch.json sementara dihapus.

Status edge runtime: kontainer supabase_edge_runtime_kampusone-local tidak disentuh dan tetap berjalan sejak 2026-12-17 03:31:06Z. Kontainer masih melayani payments dari worktree ini dengan sandbox aktif (probe tanpa sesi: 401). campus-accounts dari main tidak dilayani kontainer ini (404), karena daftar fungsinya ditetapkan saat serve dimulai.

Temuan:
- AppConfig.hasSupabase dari main bernilai false di build release, jadi uji browser lokal kini butuh build profile atau debug.
- Login backend dari main juga membaca baris students (nim, entry_year, study_programs). Akun uji sementara sudah punya baris itu, jadi login tidak butuh migrasi 008-14.
- Baris Stage 4E di roadmap PROJECT_PROGRESS dari main masih menulis bahwa UKT baca saja dan sandbox menunggu keputusan pengguna. Baris itu milik main dan tidak diubah di checkpoint ini.
- Beranda backend dari main menampilkan galat umum di DB lokal bersama, karena query class_enrollments meminta kolom required dan reserved_seats dari migrasi 008-14 yang tidak dipasang (400). Halaman UKT tidak terpengaruh.

Berkas berubah di commit perbaikan: test/payments_txn_test.dart, supabase/tests/payments_txn_local.ps1, lib/l10n/app_en.arb dan app_localizations_en.dart hasil gen-l10n, serta docs/{HANDOFF,PROJECT_PROGRESS,CHANGELOG,DECISIONS}.md. Tanpa perubahan migrasi, seed, config.toml, config.json atau Supabase remote, dan tanpa push.

Belum diuji: Android, cabang npx yang benar-benar berhasil (di mesin ini npx tidak punya CLI Supabase), dan unit ini bersama migrasi main 008-14 di DB lokal.

Berikutnya: tinjau branch ini dan putuskan penggabungannya ke main atas persetujuan pengguna. Baris Stage 4E di roadmap sebaiknya diperbarui oleh pemiliknya.

## Unit Stage 4 · Hosting remote · 17 Desember 2026

Tujuan: build web release yang tersambung ke project Supabase remote dan di-hosting di Netlify. Batas: hanya mode `remote` baru di AppConfig dan perbaikan compile main; tidak ada perubahan skema. Kriteria selesai: analyze dan test lulus, migrasi dan Edge Function terpasang di remote atas persetujuan pengguna, lalu alur utama dicek di URL hosting.

Checkpoint kode: branch `feature/stage4-remote-hosting` dari main 86c96b2. Main sebelumnya gagal compile karena mock dan tes surat masih memakai `LearningUpload` yang dihapus unit E-Learning; kini memakai `LearningAttachment`. analyze bersih, 201 tes lulus dan 31 dilewati. Belum diuji: build release dengan URL remote dan alur di hosting.

Cara build: `flutter build web --release --dart-define=SUPABASE_MODE=remote --dart-define=SUPABASE_URL=https://<ref>.supabase.co --dart-define=SUPABASE_KEY=<publishable key>`. Jangan pakai service role key.
