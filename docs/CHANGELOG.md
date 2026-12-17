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

## 16 Desember 2026 · Stage 2E dan Stage 3

- Stage 2E mencatat verifikasi 58 tes, analyze, build demo Web/APK dan kendala Chrome headless.
- Stage 3 menambah tujuh migrasi lokal, seed sintetis, config.toml lokal, suite SQL, ERD usulan, kamus data, runbook dan mapping repository. Uji PostgreSQL PGlite lulus untuk seluruh migrasi dan assertion suite dengan stub Auth/Storage. Uji native masih pending.

Regresi akhir Stage 3 lulus. Analyze bersih, 58/58 tes Flutter lulus, build Web dan APK debug DEMO_MODE=true berhasil, git diff --check bersih. Harness PostgreSQL PGlite lulus ulang.

## Stage 3 Final Verification · 16 Desember 2026

- Memperbaiki fixture Auth seed untuk GoTrue. Tujuh migrasi historis tetap sama.
- Menambahkan runner native, catalog assertions, HTTP Auth/RLS/Storage dan contention KRS, presensi serta pembayaran. Suite business logic dipakai bersama PGlite dan PostgreSQL native.
- Mengulangi reset, Auth, constraint dan CRUD Storage privat. Signed URL serta expiry lulus. Suite Flutter demo lulus.
- Menambahkan runbook Supabase CLI 3.6 lokal dan matriks keputusan akademik pending.

## Stage 4A · Gate lokal

Migrasi 008–009 diterapkan. Edge campus-accounts terbukti lewat HTTP dengan role nyata, duplikasi email/identitas, status, dan retry partial yang tidak memiliki profil. Tes Flutter VM koneksi native 2/2 termasuk sesi aplikasi, role, logout, dan isolasi. Analyze bersih. Regresi 59 lulus (58 sebelumnya dan tes key publik), 1 tes native opt-in dijalankan terpisah. Modul belum terintegrasi dikunci pada mode backend. Unit 4B dimulai dengan RPC KRS, nilai dan master, lalu repository akademik/kelas dan UI admin. Browser/perangkat dan build kedua mode diperiksa pada regresi akhir.

## Stage 4A dan 4B

- Ditambahkan mode lokal eksplisit, repository Auth/session dan profil, dan Edge campus-accounts dengan admin aktif, audit, dan retry provisioning.
- Ditambahkan migrasi 008–014 untuk kebijakan semester, RPC KRS, nilai, master/relasi, FK roster, penawaran aktif dan cleanup komponen kelas kosong.
- KRS, enrollment, jadwal, roster, nilai dan dashboard membaca Supabase lokal. Modul lanjutan menampilkan status tersedia pada tahap berikutnya.
- Suite Stage 3 native lulus pada skema 008–013, kemudian reset seed lokal. Uji Stage 4 HTTP dan Flutter VM lulus ulang dengan 014, aturan admin dan penghapusan kelas kosong.

## Riwayat historis tim - 10355a5

## 16 Desember 2026 · Verifikasi native Stage 3
- Tujuh migrasi dan seed diterapkan bersih pada stack Supabase lokal (CLI 3.6.0, PostgreSQL 17, Docker 29.9.2) melalui supabase start dan supabase db reset --local.
- Tambah supabase/tests/native_full.sql, padanan native local_check.cjs dengan role, auth.uid() dan schema Storage asli. Seluruh tujuh kelompok assertion lulus dan transaksi di-rollback.
- Tambah supabase/tests/native_contention.ps1. KRS dua koneksi pada kursi terakhir kelas 034 lulus: B menunggu lock ±4,5 detik lalu ditolak class_full setelah A commit, dan memakai kursi setelah A rollback. Roster bertambah tepat satu pada kedua skenario.
- Tambah supabase/tests/native_http.ps1. 34 pemeriksaan HTTP lulus untuk login password GoTrue, JWT tidak valid, isolasi PostgREST per peran, RPC, schema campus_private tidak terekspos, upload/download Storage langsung diblokir, MIME bucket terbit, serta signed URL valid dan yang dirusak.
- Perbaikan seed.sql: user auth seed kini memiliki instance_id, timestamp dan kolom token string kosong. Sebelumnya Admin Auth API menjawab 404 lalu 500 sehingga user seed tidak dapat diberi password uji. Stub auth.users di local_check.cjs diperluas dengan kolom yang sama. Password tetap tidak disimpan di seed.
- native_smoke.sql lulus pada stack native.

## 16 Desember 2026 · Stage 4 unit Auth Supabase
- Login email/password memakai Supabase Auth bila aplikasi berjalan tanpa DEMO_MODE dengan URL dan publishable key. Baru: lib/features/auth/repositories/supabase_auth_repository.dart. Akun dipetakan dari sesi dan baris profiles (id, full_name, role, active) dengan adapter role eksplisit.
- AuthRepository kini punya restoreSession, signOut dan sessionEnded. authModeProvider memilih demo, Supabase atau tidak tersedia. Sesi dipulihkan di main.dart sebelum frame pertama. Logout membersihkan state aplikasi lalu sesi Supabase.
- Halaman login di mode backend menyembunyikan akun demo dan menampilkan pesan ID/EN terpisah untuk kredensial salah, akun tidak tersedia, rate limit, jaringan dan galat tak terduga. Teks authUnavailable diperbarui karena Auth sudah terintegrasi.
- http ^1.7.0 menjadi dependency langsung (sebelumnya transitif, versi terkunci sama).
- Tes baru: test/auth_supabase_test.dart (14, backend HTTP palsu), test/auth_session_test.dart (12, state sesi dan halaman login), dan test/integration/supabase_auth_local_test.dart (5, dilewati kecuali dijalankan lewat supabase/tests/auth_local.ps1). Fake di test/remediation_session_test.dart disesuaikan dengan antarmuka baru.
- Skrip baru: supabase/tests/auth_local.ps1 (akun sementara, password acak, dibersihkan lagi) dan supabase/scripts/set_local_password.ps1 (password uji user seed diketik pengguna, hanya untuk 127.0.0.1).

Verifikasi: flutter analyze bersih. flutter test 84 lulus dan 5 dilewati (integrasi). auth_local.ps1 lulus 5/5 dengan sisa 0 profil dan 0 user Auth. Build Web release dengan config lokal berhasil. Uji browser terhadap stack lokal berhasil untuk password salah, login admin dan mahasiswa, navigasi sesuai peran, profil dari backend, pemulihan sesi saat reload, serta logout (POST /auth/v1/logout 204, token lokal terhapus). Build APK debug demo gagal karena instalasi NDK 27.0.12077973 di mesin ini tidak lengkap. Penyebabnya lingkungan, bukan kode.


## Resolusi merge Stage 4A/4B

- Auth gabungan mempertahankan profil akademik, guard sesi dan client terinjeksi, dengan galat bertipe ID/EN dan penanganan akun yang tidak tersedia.
- Fixture GoTrue, kebijakan semester dan runner direkonsiliasi. Tes tambahan mencakup identitas akademik hilang, race login/logout, restore tertunda, JWT invalid, schema privat, signed URL dimodifikasi dan contention rollback.

- Verifikasi pascamerge lulus untuk basis data, Auth, Stage 4A/4B, Chrome headless dan empat build debug. Runner Chrome membersihkan profil temporer Windows melalui fallback yang memeriksa path lokal.

### Riwayat kontribusi main sebelum integrasi

## 16 Desember 2026 · Stage 4 unit tampilan fitur yang belum terhubung

- FeatureUnavailable (lib/core/errors/feature_unavailable.dart) dilempar provider repository dashboard, akademik, dosen, pembayaran dan presensi di mode backend, menggantikan StateError berbahasa Inggris dan galat domain yang menyesatkan.
- causedBy<T> (lib/core/errors/error_cause.dart) mengenali galat yang dibungkus ProviderException Riverpod 3.
- NotConnectedView dan ErrorStateView di lib/shared/widgets/app_states.dart, dengan kunci l10n baru notConnectedTitle, notConnected dan loadFailed (ID/EN).
- Beranda mahasiswa dan dosen, daftar kelas, halaman akademik (akademik, KRS, nilai, jadwal) dan jadwal dosen tidak lagi menampilkan exception atau teks e-learning. Admin, e-learning, presensi, pembayaran, surat dan notifikasi menampilkan pesan belum terhubung di mode backend. Mode demo tidak berubah.
- Perbaikan: /finance tidak lagi crash di mode backend, karena on PaymentIssue tidak menangkap ProviderException. Provider pembayaran tidak lagi dicoba ulang dan tidak lagi mencatat Uncaught Error di konsol.
- learningDemoProvider ditambahkan mengikuti pola attendanceDemoProvider dan paymentDemoProvider.
- Tes baru: test/not_connected_test.dart (26).

Verifikasi: flutter analyze bersih. flutter test 110 lulus dan 5 dilewati. Uji browser build Web release dengan config lokal dan tiga akun sementara: semua rute mahasiswa, dosen dan admin yang belum terintegrasi menampilkan pesan belum terhubung, profil/pengaturan/login/logout tetap berfungsi, dan konsol tanpa Uncaught Error. Akun sementara dihapus lagi.
## 16 Desember 2026 · Stage 4 unit repository Supabase notifikasi

- SupabaseNotificationRepository (lib/features/notifications/repositories/supabase_notification_repository.dart) membaca 100 notifikasi terbaru milik pengguna, menghitung yang belum dibaca dan menandai baca lewat RPC mark_notifications_read. noticeFromRow dan noticeRoute memetakan baris server ke model aplikasi.
- NotificationRepository dan MockNotificationRepository menjadi async. noticeListProvider dan unreadCountProvider memuat data tanpa retry otomatis. unreadNoticesProvider tetap memberi angka lencana.
- Halaman notifikasi menampilkan loading, galat umum dengan Coba lagi, tombol Muat ulang dan pesan "Tindakan gagal" bila penandaan gagal. Di mode backend UUID tidak ditampilkan. Surat tanpa status tidak lagi crash.
- Kunci l10n baru actionFailed dan refresh (ID/EN).
- Tes baru: test/notifications_backend_test.dart (12) dan test/integration/supabase_notifications_local_test.dart (2, dijalankan lewat supabase/tests/notifications_local.ps1).

Verifikasi: flutter analyze bersih. flutter test 122 lulus dan 7 dilewati (termasuk 2 tes integrasi notifikasi yang hanya berjalan lewat skrip lokal). notifications_local.ps1 lulus 2/2 dengan sisa 0 notifikasi, 0 profil dan 0 user Auth. Uji browser build Web release dengan config lokal untuk mahasiswa (ID) dan admin (EN): daftar, jam lokal, tandai satu, buka notifikasi, status baca setelah reload dan rute per peran berfungsi. Konsol tanpa Uncaught Error. Akun sementara dihapus lagi.
## 16 Desember 2026 · Stage 4 unit repository Supabase surat digital
- Migrasi lokal 20261216190000_letter_drafts.sql: RPC save_letter untuk membuat draf, mengubah draf atau revisi milik sendiri dan opsional langsung mengajukan. Belum dipasang ke Supabase remote.
- LetterRepository menjadi async dengan attachments dan studentNumber. Mock tetap membaca store demo.
- SupabaseLetterRepository baru: daftar lewat RLS beserta riwayat status, save_letter, transition_letter, nomor dokumen dari issued_letters, dan kode galat server dipetakan ke LetterIssue.
- letterListProvider baru tanpa retry otomatis. Halaman surat punya loading, galat umum dengan Coba lagi, memuat ulang daftar setelah setiap perubahan, mengambil NIM dari server, menyembunyikan lampiran di mode backend dan menampilkan referensi pendek untuk UUID. Beranda mahasiswa membaca surat terakhir dari provider yang sama.
- Tes baru: test/letters_backend_test.dart (11) dan test/integration/supabase_letters_local_test.dart (3, dijalankan lewat supabase/tests/letters_local.ps1). Tes surat di campus_services_test disesuaikan ke antarmuka async.

Verifikasi: flutter analyze bersih. flutter test 133 lulus dan 10 dilewati (termasuk 3 tes integrasi surat yang hanya berjalan lewat skrip lokal). letters_local.ps1 lulus 3/3 dengan sisa 0 baris. Uji browser mahasiswa (ID) dan admin terhadap stack lokal lulus, dari draf sampai dokumen terbit dan notifikasi.
## 17 Desember 2026 · Stage 4 unit repository Supabase UKT tahap baca
- PaymentRepository menjadi async dengan transactions. Mock tetap membaca store demo beserta kontrol simulasinya.
- SupabasePaymentRepository baru: tagihan beserta kode semester dan riwayat transaksi lewat RLS. Transaksi menunggu yang lewat batas waktu tampil kedaluwarsa. Aksi transaksi belum tersedia di mode backend.
- paymentSummaryProvider dan paymentHistoryProvider tanpa retry otomatis. Halaman UKT punya loading dan galat umum dengan Coba lagi, menyembunyikan kontrol bayar di mode backend dan menampilkan semester tagihan di riwayat. Kunci l10n baru payServer (ID/EN).
- Tes baru: test/payments_backend_test.dart (11) dan test/integration/supabase_payments_local_test.dart (4, dijalankan lewat supabase/tests/payments_local.ps1). Tes pembayaran lama disesuaikan ke antarmuka async.

Verifikasi: flutter analyze bersih. flutter test 144 lulus dan 14 dilewati (termasuk 4 tes integrasi UKT yang hanya berjalan lewat skrip lokal). payments_local.ps1 lulus 4/4 dengan sisa 0 baris. Uji browser mahasiswa ID/EN terhadap stack lokal lulus.


## Integrasi PR #3-#6

PR #3-#6 diintegrasikan. Rute notifikasi, surat, UKT memakai Supabase client terinjeksi. Availability membatasi modul tertunda, sementara dashboard akademik, KRS, jadwal dan nilai tetap aktif. Migrasi save_letter menjadi migrasi ke-15. Urutan riwayat UKT dinyatakan eksplisit dari terbaru.


Regresi integrasi PR #3-#6 lulus pada 15 migrasi lokal, 148 tes reguler, seluruh 16 tes opt-in, smoke Chrome dan empat build debug. Android fisik masih pending.

## 17 Desember 2026 · Stage 4 unit E-Learning Supabase
- Migrasi supabase/migrations/20261217110000_learning_workflows.sql (dipasang lokal lewat psql dan dicatat di schema_migrations): policy Storage per path untuk campus-materials, campus-assignments dan campus-submissions, daftar MIME yang diizinkan, akses baca attachment_objects untuk e-learning, serta RPC register_learning_file, save_learning_item, delete_learning_item, mark_learning_material, submit_assignment, grade_submission dan discard_learning_file (campus_private security definer dengan pembungkus public security invoker, hanya authenticated). Notifikasi learningPublished dan feedback dikirim server.
- LearningRepository menjadi async dengan LearningBoard dan LearningAttachment. Mock tetap untuk mode demo. SupabaseLearningRepository dan SupabaseLearningStorage baru: unggah berkas dengan nama UUID, daftarkan, simpan atau kumpulkan, lalu hapus berkas yang dilepas; unduh lewat signed URL 60 detik. Kode galat server dan Storage dipetakan ke LearningIssue (termasuk inUse dan file baru).
- learningBoardProvider dan learningRosterProvider tanpa retry otomatis. Halaman e-learning punya loading, galat umum dengan Coba lagi, tombol sibuk saat menyimpan, tombol Unduh berkas di mode backend dan pesan untuk berkas ditolak, item terpakai serta pengumpulan terkunci. Beranda mahasiswa dan dosen membaca provider yang sama. Kunci l10n baru learnCheck, learnFileOpen, learnFileRule, learnInUse dan learnLocked (ID/EN).
- Notifikasi learningPublished dan feedback dari server kini menampilkan judul item (payload.title), bukan isi kosong.
- Tes baru: test/learning_backend_test.dart (25), satu tes pemetaan notifikasi e-learning di notifications_backend_test, dan test/integration/supabase_learning_local_test.dart (5, dijalankan lewat supabase/tests/learning_local.ps1). Tes e-learning lama disesuaikan ke antarmuka async.

Verifikasi: flutter analyze bersih. flutter test 170 lulus dan 19 dilewati (termasuk 5 tes integrasi e-learning yang hanya berjalan lewat skrip lokal). learning_local.ps1 lulus 5/5 dengan sisa 0 baris dan 0 objek Storage. Uji SQL rollback migrasi 25/25. Uji browser ID/EN terhadap stack lokal lulus dari terbit materi berkas sampai feedback terlihat.

## 17 Desember 2026 · Stage 4 unit UKT tahap transaksi
- Edge Function baru supabase/functions/payments dengan action info, start, check, cancel dan simulate (sandbox saja) untuk mahasiswa aktif. Fungsi mengambil jumlah dari tagihan, menjaga idempotensi checkout_key, memakai ulang transaksi menunggu dan memberi batas 15 menit dengan referensi SIM-VA- atau SIM-QRIS-. Hasil final dicatat lewat apply_verified_payment. Tanpa migrasi baru.
- SupabasePaymentRepository bertransaksi lewat fungsi itu, memetakan galat ke PaymentIssue tanpa teks backend dan membaca flag sandbox dari server. Provider baru paymentSandboxProvider.
- Halaman UKT mode backend menampilkan form bayar, referensi gateway, hitung mundur dari expires_at server, Periksa status dan Batalkan transaksi. Tombol sandbox hanya muncul bila server mengizinkan. Tujuh kunci l10n baru (ID/EN).
- Tes baru: test/payments_txn_test.dart (19) dan test/integration/supabase_payments_txn_local_test.dart (8, dijalankan lewat supabase/tests/payments_txn_local.ps1 [-Sandbox on|off]). test/payments_backend_test.dart disesuaikan.

Verifikasi: flutter analyze bersih. flutter test 163 lulus dan 22 dilewati. payments_txn_local.ps1 lulus 7 dan melewati 1, baik saat sandbox aktif maupun mati, dengan sisa data 0. Uji browser di port 8613 lulus: VA sampai Lunas, QRIS sampai batal dan label bahasa Inggris.

Integrasi main (PR #7): merge 0f87540 menggabungkan origin/main 17fabc3. Provider UKT memakai supabaseClientProvider, dan tes baru membuktikan repository transaksi memanggil fungsi lewat client itu. payments_txn_local.ps1 memakai Supabase CLI dari PATH, lalu npx bila tidak ada, dengan pola $root dan KAMPUSONE_TEST_FLUTTER dari main. Label bahasa Inggris payVa, payQris, payConfirm dan payReceipt kini memakai Simulated. Verifikasi: analyze bersih, flutter test 168 lulus dan 24 dilewati, payments_txn_local.ps1 lulus 7 dan melewati 1 dengan sisa 0. Uji browser build profile di port 8613 lulus: VA sampai Lunas, QRIS sampai batal, dan label bahasa Inggris baru tampil.

## 17 Desember 2026 · Stage 4 hosting remote

- `AppConfig.allowsBackend` menambah mode `SUPABASE_MODE=remote`: hanya HTTPS ke `<ref>.supabase.co` tanpa port, query atau fragment, dengan key publik, dan boleh di build release. Mode `local` tidak berubah: hanya host lokal dan tidak di build release.
- Memperbaiki main yang gagal compile setelah PR #8 dan #10: mock surat dan tes surat kini memakai `LearningAttachment`, sama dengan antarmuka `LetterRepository`. Berkas hasil gen-l10n diperbarui sesuai ARB.
- Hasil: flutter analyze bersih, flutter test 201 lulus dan 31 dilewati.
