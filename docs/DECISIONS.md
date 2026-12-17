# Keputusan dan batas aturan · 15 Desember 2026

Catatan ini memisahkan arahan pengguna, perilaku kode saat audit dan hal yang perlu diputuskan. Tanggal keputusan historis tidak diketahui.

## Arahan pengguna
Pertahankan desain KampusOne, requirement, ERD dan arsitektur. Audit dahulu agar tahap Admin tidak dibangun di atas asumsi yang belum dikonfirmasi. Perubahan aplikasi, Stage 2D, commit, push dan perubahan database remote memerlukan persetujuan sesuai ruang lingkup pengguna.

## Kontrak yang diamati di a8f4a2b
- Pertahankan pembagian core, shared dan features. Halaman menggunakan provider Riverpod dan antarmuka repository. Gunakan batas ini agar penggantian sumber data dapat diuji terpisah dari tampilan.
- go_router membangun route dari navItems. Akses menu dan implementasi halaman perlu ditinjau bersama. Pemeriksaan peran di klien hanya mengatur UI.
- Satu MockDatabase per ProviderScope mempertahankan hasil publikasi saat logout dan login ulang dalam proses yang sama. Restart mengembalikan seed. Jangan menyamakan ini dengan persistensi.
- Demo hanya aktif dengan DEMO_MODE=true di luar release. Untuk uji lokal tanpa backend gunakan flutter run -d chrome --dart-define=DEMO_MODE=true tanpa config remote.
- Gunakan token, widget bersama dan ARB ID/EN. Ubah katalog sumber saat pengembangan terotorisasi dan hasilkan ulang lokalisasi lewat flutter gen-l10n.
- Waktu seed 14 Desember 2026, semester aktif sm-5 dan penawaran sm-6. KRS dapat diubah ketika draft atau revision_required. Pengajuan menghasilkan submitted. UI memeriksa kuota, prasyarat, bentrok dan batas demo 9 SKS.
- IF501 memakai bobot awal 30/30/40. Target bobot positif berjumlah 100 dan skor 0–100. Publikasi membutuhkan seluruh komponen peserta. FinalGrade mengunci kelas. IPK memakai rata-rata berbobot SKS. Skala demo hanya A, A- dan B.

## Keputusan yang masih terbuka
Instruksi proyek bagian 4 menetapkan admin sebagai pemberi keputusan KRS. Lima status adalah draft, submitted, revision_required, approved dan rejected. Persetujuan menghasilkan enrollment. Mahasiswa hanya mengakses data sendiri dan kelas yang diikuti. Dosen hanya mengelola kelas sendiri. Nilai hanya terlihat setelah terbit. Akun dibuat admin tanpa registrasi publik. QR demo berganti tiap 30 detik dengan validasi sesi, waktu, radius, enrollment dan duplikasi. Pembayaran Stage 2 hanya simulasi. Auth nyata, akun lewat backend aman dan RLS diperlukan sebelum penggunaan nyata.

Masih terbuka kebijakan skala nilai, kelulusan, pengulangan, batas SKS, reservasi kuota, pembatalan publikasi dan skema fisik.

## Stage 2R-1 · 15 Desember 2026
- Pengguna menyetujui 2R-1 saja. 2R-2 dan 2R-3 mendahului 2D yang ditunda.
- Profil sesi menentukan mahasiswa dan dosen. KRS dicari dengan pasangan mahasiswa dan semester. ID item mencakup ID KRS dan kelas. Pilihan divalidasi saat tambah dan diperiksa ulang saat submit sebelum status berubah.
- Ambang lulus demo sementara adalah 60 dari 100 (FinalGrade.demoPassScore). Nilai lebih rendah mendapat E/0, tetap masuk penyebut IPK dan tidak menambah SKS lulus atau memenuhi prasyarat. Nilai lulus tetap memakai skala demo lama. Konfirmasi ambang, pengulangan dan skala sebelum produksi.
- Enrollment menjadi sumber roster dan jumlah peserta kelas aktif. reservedSeats mewakili kursi simulasi penawaran semester depan yang belum memiliki roster. Draft atau submitted tidak membuat enrollment.
- Penugasan dosen diperiksa ulang untuk setiap mutasi. Komponen dan enrollment harus berasal dari kelas yang sama. Bobot diganti satu set lengkap agar kegagalan tidak menyisakan sebagian perubahan.
- Profil tambahan adalah fixture mock untuk tes dan tidak memperluas daftar akun login demo. Otorisasi ini terbatas pada aplikasi simulasi.

## Kontribusi dan tampilan setelah 2R-1
Pengguna menyetujui integrasi selektif dan perubahan visual sebelum 2R-2. Sumber fungsi tetap workspace. ZIP hanya memasok pola pencarian kelas, kalender, tautan dan presentasi. Lihat CONTRIBUTION_AUDIT untuk konflik SQL serta versi. E-Learning hanya menampilkan enrollment dan metadata materi yang tersedia. Pencarian tidak menciptakan materi, progres, tugas atau hak akses.

Gunakan panduan visual lampiran dan docs/design-system.md di ZIP sebagai acuan sementara karena screenshot belum tersedia. Komponen AppCard, BlueBanner, HeaderStack, ServiceIcon dan CardGrid menyatukan pola visual. Ponsel memakai tujuan utama tiap peran, tablet sidebar ikon mulai 600 px dan desktop sidebar dengan label mulai 1024 px. KRS dan nilai mahasiswa tersedia langsung di sidebar. Tujuan yang belum siap dikelompokkan di Profil > Lainnya dan tetap memiliki placeholder. Otorisasi tidak berubah.

## Acuan visual download.png
Gambar yang dilampirkan pengguna menggantikan acuan sementara unit 3 untuk tampilan mobile. Gunakan header terintegrasi, identitas akun aktif, ringkasan bertumpuk, kartu nilai berbaris dan pilihan tanggal pada header. Pertahankan sidebar dan grid untuk layar lebar. Tren nilai tetap dapat dibuka melalui ikon grafik. Ikuti layanan yang tersedia pada setiap peran. Contoh foto, label status, angka, progres, SSO, QR, pembayaran, dan tanda tangan pada gambar tidak memberi izin menambah data atau alur bisnis.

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

## Stage 3 · Keputusan fondasi

- UUID dan scope FK majemuk menjaga hubungan antar kelas, enrollment, pertemuan dan penilaian. Gunakan integer rupiah, timestamptz untuk kejadian dan Asia/Jakarta untuk jadwal lokal.
- Identitas dan role dari Auth/profile aktif. RLS untuk baca. RPC aktor atau service-role untuk mutasi atomik sesuai trust boundary. Bucket privat dilayani melalui backend dan URL bertanda tangan.
- KRS menggunakan lock konservatif sampai perilaku konkurensi dan beban teruji. Keputusan kampus mengenai kurikulum, nilai mutu, status akademik, penomoran dan legalitas surat, geofence, dan settlement terlambat tetap perlu konfirmasi institusi.
- PGlite digunakan untuk menguji eksekusi PostgreSQL saat stack native belum tersedia. Pengujian HTTP Supabase dan konkurensi dua koneksi dipertahankan sebagai syarat verifikasi native.

## Stage 3 Final Verification · Konfirmasi kebijakan

| Kebijakan perlu konfirmasi | Perilaku sementara dan lokasi | Dampak Stage 4 |
| --- | --- | --- |
| Batas SKS dan periode KRS | Demo 9 SKS dan semester penawaran demo. SQL menyimpan max_credits pada study_plans dan memeriksa saat keputusan. Kebijakan periode pengajuan/perubahan belum dimodelkan sebagai kalender institusi. | Tentukan sumber batas per mahasiswa dan periode sebelum membuka submit KRS nyata. |
| Prasyarat dan kelulusan | SQL decide_study_plan memerlukan final_grades.passed untuk mata kuliah prasyarat yang terdaftar. | Validasi daftar prasyarat, aturan ekuivalensi, dan ambang lulus sebelum migrasi data resmi. |
| Konversi angka/huruf, bobot, IPS/IPK | Grade publication menghitung nilai berbobot dan memerlukan jumlah bobot 100. Nilai mutu dan kelulusan dikirim adapter tepercaya. Requirement menetapkan IPS/IPK berbobot SKS. | Konfirmasi skala mutu, aturan mengulang mata kuliah dan pembulatan sebelum publikasi nyata. Bobot per kelas dapat dikonfigurasi. |
| Presensi dan geofence | Slot 30 detik sudah disepakati. Window berdasarkan waktu server, radius per sesi, kehadiran unik per pertemuan. Seed radius 100 m. | Konfirmasi batas durasi/radius, toleransi akurasi dan prosedur pengecualian. Dapat dikonfigurasi kemudian. Validasi QR dan lokasi tepercaya diperlukan untuk penggunaan nyata. |
| UKT | Nominal integer dikunci setelah checkout; sukses melalui event tepercaya. Event terlambat melewati expiry ditolak kecuali event expiry. | Tetapkan masa tagihan/checkout, rekonsiliasi, refund, dan settlement terlambat sebelum mengaktifkan gateway. |
| Surat digital | Workflow verifikasi dan nomor SIM disimpan dalam migrasi verified_events. | Konfirmasi jenis surat, penomoran, pihak penandatangan, dan retensi sebelum menerbitkan surat resmi. |

## Stage 4 · Keputusan pengguna

Gunakan aturan akademik simulasi yang configurable di server, pertahankan histori akademik dan mode demo, dan kerjakan 4A lalu 4B setelah gate. Integrasi menggunakan Supabase lokal terlebih dahulu. Operasi remote dan Stage 4C menunggu persetujuan. Pemilihan gateway sandbox pada Stage 4E. Auth email/password, provisioning mahasiswa dan dosen oleh admin, keputusan KRS oleh admin, QR 30 detik dan geofence tetap menjadi requirement. Client debug hanya menerima anon/publishable key dan endpoint loopback atau alias emulator; remote belum diaktifkan.

## Riwayat historis tim - 10355a5

## Stage 3 · Verifikasi native · 16 Desember 2026

- psql dijalankan di dalam kontainer supabase_db_kampusone-local karena psql host belum terpasang. Skrip uji menolak berjalan bila API_URL bukan 127.0.0.1, sehingga tidak dapat mengenai Supabase remote.
- User seed dibuat kompatibel dengan GoTrue (instance_id nol, timestamp, kolom token string kosong) tanpa menyimpan password. Uji HTTP memberi password acak lewat Admin Auth API lokal pada saat tes, tidak mencetaknya, lalu stack direset. Alasan: login HTTP lokal dibutuhkan Stage 4 dan pengujian, sedangkan seed tetap tanpa kredensial.
- Port bawaan 54321–54324 dipertahankan. Stack Supabase lokal proyek lain (blackjack-live) dihentikan dengan backup volume agar tidak bentrok, atas persetujuan pengguna. config.toml tidak diubah.

## Lingkungan backend pengembangan · 16 Desember 2026

- Pengembangan memakai Supabase lokal (Docker) dan bukan satu project remote bersama. Setiap anggota mengisi config.json lokalnya sendiri. Alasan: anggota tidak saling menimpa data atau skema, project remote pengguna sedang paused, dan stack lokal sudah terverifikasi pada Stage 3.
- Sumber kebenaran skema tetap supabase/migrations di repo. Perubahan tabel langsung lewat Dashboard tidak dipakai. Alasan: dengan project terpisah per anggota, skema hanya seragam bila semua menerapkan migrasi yang sama.
- Project remote bersama tetap dibutuhkan untuk demo lintas perangkat. Penerapan migrasi ke remote menunggu persetujuan pengguna.

## Stage 4 · Auth Supabase · 16 Desember 2026

- Mode auth dipilih authModeProvider: demo bila DEMO_MODE aktif (bukan release), Supabase bila config berisi URL dan key, selain itu tidak tersedia. Alasan: halaman login dan repository dapat diuji dengan override tanpa mengubah konstanta kompilasi. Demo menang atas config agar perilaku demo tidak berubah.
- AuthAccount membawa snapshot Profile dari backend. Demo mengisi null dan tetap membaca store mock yang hidup. Alasan: provider profil tidak bergantung pada mock di mode backend, dan tes lama yang mengubah profil mock tetap valid.
- Akun nonaktif dan user Auth tanpa profil diperlakukan sama, yaitu akun tidak tersedia, lalu sesinya dihapus. Alasan: RLS profiles hanya menampilkan profil aktif milik sendiri, sehingga klien tidak dapat membedakan keduanya tanpa membuka data tambahan.
- Role dari profiles dipetakan eksplisit. Role tak dikenal adalah galat kompatibilitas dan sesinya dihapus. Pesan galat backend tidak diteruskan ke UI.
- Sesi tersimpan dipulihkan sebelum frame pertama di main.dart. Alasan: halaman login tidak berkedip saat reload. Bila offline saat pemulihan, sesi tersimpan dibiarkan untuk percobaan berikutnya. Bila profil nonaktif atau tidak cocok, sesi dihapus.
- sessionEnded hanya meneruskan signedOut saat tidak ada sesi aktif. Alasan: onAuthStateChange GoTrue adalah ReplaySubject yang mengulang event lama ke listener baru.
- http menjadi dependency langsung untuk menangkap ClientException sebagai galat jaringan. Versinya sama dengan yang sudah terkunci di pubspec.lock.
- Uji integrasi memakai akun sementara, bukan user seed, dengan password acak lewat environment. Password user seed untuk uji manual diketik pengguna lewat skrip lokal. Alasan: tidak ada password di repo, dokumen atau log, dan uji otomatis tidak menimpa password milik pengguna.

## Keputusan merge Auth

Konfigurasi memakai satu client terinjeksi. AuthMode menentukan demo, backend dan tidak tersedia. Role berasal dari profil aktif dan akses akademik memerlukan NIM atau NIDN. Profil nonaktif dan hilang memakai pesan bersama karena RLS tidak membedakan keduanya. Restore berjalan setelah render awal dan tidak memblokir layar login. Revision guard membatalkan hasil lama dan logout menunggu login yang sedang berjalan sebelum mencabut sesi. Backend lokal Android fisik memakai ADB Reverse dan endpoint loopback dalam build debug.

### Riwayat kontribusi main sebelum integrasi

## Stage 4 · Tampilan fitur yang belum terhubung · 16 Desember 2026

- Fitur tanpa repository Supabase ditandai dengan FeatureUnavailable yang dilempar provider repository. Galat ini diturunkan dari Error. Alasan: Riverpod 3 tidak mencoba ulang Error, sama seperti StateError sebelumnya, sedangkan Exception dicoba ulang hingga 10 kali dan setiap kegagalan tercatat di konsol.
- UI tidak menampilkan isi exception. FeatureUnavailable menjadi "Fitur ini belum terhubung ke server." tanpa tombol ulang, karena mencoba lagi tidak mengubah hasil. Galat lain menjadi "Data tidak dapat dimuat." dengan tombol Coba lagi. Alasan: mapping Stage 4 melarang pesan backend mentah di UI.
- Pesan tidak menyebut mode demo. Alasan: mode demo tidak tersedia di build release, sehingga pengguna nyata tidak dapat mengikuti petunjuk itu.
- Halaman memutuskan "belum terhubung" dari galat provider repository, atau dari flag demo yang sama dengan yang dipakai provider (campusServicesDemo, learningDemoProvider), dan hanya bila repository memang tidak ada. Alasan: tes lama yang meng-override repository atau flag demo tetap berlaku, dan pesan akses tetap muncul di mode demo untuk peran yang salah.
- Pengenalan galat memakai causedBy<T>, yang membuka ProviderException. Alasan: di Riverpod 3, ref.watch dan ref.read pada provider yang gagal melempar ProviderException, bukan galat aslinya.
- PaymentIssue.forbidden dan AttendanceIssue.unavailable tetap dipakai untuk profil atau peran yang tidak cocok di mode demo. Hanya mode tanpa demo yang memakai FeatureUnavailable.
## Stage 4 · Repository Supabase notifikasi · 16 Desember 2026

- Notifikasi dipilih sebagai unit berikutnya. Alasan: repository dashboard, akademik, dosen dan admin sudah dikerjakan di branch stage-4-integration, jadi unit itu akan bekerja ganda dan menambah konflik.
- NotificationRepository menjadi async, termasuk mock. Alasan: Supabase hanya bisa async, dan satu antarmuka untuk mock dan Supabase menjaga pola UI, Riverpod lalu repository.
- Daftar dan jumlah belum dibaca dimuat lewat FutureProvider tanpa retry otomatis. Alasan: halaman sudah menyediakan Coba lagi dan Muat ulang, sedangkan retry bawaan Riverpod 3 mengulang permintaan gagal di latar dan mencatat Uncaught Error.
- Penandaan baca hanya lewat RPC mark_notifications_read, karena klien tidak punya izin update pada tabel. mark mengembalikan true hanya bila notifikasi milik pengguna berubah dari belum dibaca, dan mock disamakan.
- Query tetap memfilter recipient_id walau RLS sudah membatasi, memilih event yang dikenal aplikasi saja dan mengambil maksimal 100 terbaru. Alasan: indeks inbox terpakai dan angka lencana sama dengan isi daftar.
- Di mode backend referensi UUID tidak ditampilkan dan tidak diperiksa di klien. Alasan: UUID tidak bermakna bagi pengguna, dan halaman tujuan sendiri yang menyatakan data tidak ada atau belum terhubung.
- Halaman membedakan sumber notifikasi dari jenis repository (MockNotificationRepository), bukan dari flag demo global. Alasan: tes lama memakai repository mock tanpa flag demo, dan pemeriksaan store demo hanya bermakna bila notifikasi berasal dari store itu.
- Realtime tidak dikerjakan pada unit ini. Alasan: tabel notifications belum masuk publikasi supabase_realtime dan menambahkannya butuh migrasi.
## Stage 4 · Repository Supabase surat digital · 16 Desember 2026

- Menambah RPC save_letter, bukan memberi izin insert atau update pada letter_requests. Alasan: skema membatasi klien ke SELECT dan semua perubahan status lewat fungsi yang mencatat riwayat, audit dan notifikasi. Pengguna memilih opsi migrasi ini.
- save_letter memakai change_letter_status yang sudah ada untuk mengajukan. Alasan: aturan transisi, catatan wajib dan notifikasi tetap di satu tempat dan sama dengan transition_letter.
- Jenis surat yang sudah tersimpan tidak bisa diganti lewat save_letter. Alasan: identity_snapshot dan riwayat dibuat untuk satu jenis, dan halaman memang tidak menyediakan penggantian jenis.
- Nomor migrasi 20261216190000 dipilih sesudah 20261216000014 milik stage-4-integration. Alasan: urutan migrasi tetap benar setelah kedua branch digabung.
- Lampiran ditunda dan tombolnya disembunyikan bila repository tidak mendukung (attachments false). Alasan: unggah ke bucket privat butuh alur Storage tersendiri, dan pengguna memilih menunda.
- Halaman memuat ulang daftar setelah setiap perubahan, berhasil maupun ditolak. Alasan: penolakan server bisa berarti status sudah diubah pihak lain, jadi tampilan harus mengikuti server.
- Daftar dimuat lewat FutureProvider tanpa retry otomatis, sama dengan notifikasi. Alasan: halaman sudah menyediakan Coba lagi, dan retry bawaan Riverpod 3 mencatat Uncaught Error.
- Riwayat dari server diurutkan menurut waktu lalu urutan status, dan kolom status menang bila riwayat tertinggal. Alasan: draf dan pengajuan langsung bisa tercatat pada waktu yang sama, dan status di letter_requests adalah sumber kebenaran.
- UUID ditampilkan sebagai 8 karakter terakhir, sedangkan rute ?ref= tetap memakai UUID lengkap. Alasan: UUID panjang tidak terbaca. Awalan UUID seed sama semua, sedangkan akhiran UUID acak tetap acak.
## Stage 4 · Repository Supabase UKT tahap baca · 17 Desember 2026

- UKT dikerjakan dua tahap, baca dulu lalu transaksi. Alasan: klien hanya boleh SELECT pada bills dan payments, sedangkan membuat dan menyelesaikan transaksi hanya untuk service role. Tahap transaksi butuh fungsi server tersendiri.
- Tidak menambah migrasi atau RPC untuk klien. Alasan: hasil pembayaran harus datang dari gateway, dan memberi klien jalan menulis transaksi akan melemahkan aturan itu.
- Di mode backend, kontrol bayar disembunyikan lewat transactions false, bukan ditampilkan lalu gagal. Alasan: pengguna tidak diajak memulai pembayaran yang pasti tidak bisa diproses.
- Transaksi menunggu yang lewat batas waktu ditampilkan kedaluwarsa tanpa menulis ke database. Alasan: gateway tidak bisa lagi menyelesaikannya, sedangkan pencatatan status final tetap milik server.
- semesterId pada Bill dari server berisi kode semester, bukan UUID. Alasan: halaman memberi label dari kode, sama dengan store demo, dan UUID tidak bermakna bagi pengguna.
- Riwayat menampilkan semester tagihan, bukan ID tagihan. Alasan: ID tagihan server berupa UUID dan tidak bermakna bagi mahasiswa.
- Tagihan dan riwayat dimuat lewat FutureProvider tanpa retry otomatis, sama dengan surat dan notifikasi. Alasan: halaman sudah menyediakan Coba lagi.
- Halaman admin UKT tidak diubah. Alasan: bagian admin dikerjakan di branch stage-4-integration.


## Integrasi PR #3-#6

Main menjadi baseline bersama setelah integrasi disetujui. Sinkronkan main, buat feature branch, implementasikan dan uji, commit dan push branch tersebut, ajukan PR ke main, review dan merge, lalu sinkronkan main sebelum fitur baru. Branch rencana: feature/stage4-attendance, feature/stage4-elearning, feature/stage4-payment-gateway, feature/stage4-letters-completion, feature/stage4-notifications-completion, test/stage4-integration, feature/ui-ux-polishing.

## Stage 4 · E-Learning Supabase · 17 Desember 2026

- Berkas e-learning disimpan langsung oleh klien ke tiga bucket lewat policy Storage per path, didaftarkan lewat RPC register_learning_file dan dibuka lewat signed URL 60 detik. Ini menggantikan keputusan Stage 3 "bucket privat dilayani backend" khusus untuk campus-materials, campus-assignments dan campus-submissions. Avatar, surat dan dokumen terbit tetap backend saja. Alasan: keputusan pengguna; berkas kuliah perlu diunggah dan diunduh tanpa Edge Function.
- Nama objek dibuat aplikasi: <kelas>/<uuid>.<ext> untuk materi dan tugas, <kelas>/<mahasiswa>/<uuid>.<ext> untuk pengumpulan. Nama asli disimpan di attachment_objects. Alasan: policy cukup membaca path, dan nama pengguna tidak bisa menimpa atau menebak objek lain.
- Daftar MIME 18 jenis (PDF, Office, ODF, teks, CSV, gambar raster, ZIP, MP4) tanpa HTML dan SVG, maksimal 10 MiB. Klien memeriksa ekstensi dan ukuran lebih dulu, server memeriksa ulang ukuran dan jenis dari metadata Storage saat pendaftaran. Alasan: HTML dan SVG bisa menjalankan skrip saat dibuka, dan pemeriksaan klien bisa dilewati.
- Tidak ada policy UPDATE, jadi objek tidak bisa ditimpa. Objek hanya bisa dihapus pemiliknya selama belum didaftarkan. Berkas yang diganti atau itemnya dihapus dilepas oleh RPC lalu dihapus klien sebisanya. Alasan: berkas yang sudah dirujuk tidak boleh hilang dari bawah item. Objek yang tertinggal hanya terbaca oleh pengunggah dan dosen kelas; pembersihan sisi server menjadi tindak lanjut.
- Item yang materinya sudah dipelajari atau tugasnya sudah dikumpulkan tidak bisa dihapus (inUse); dosen diarahkan mengubahnya ke draf. Ini lebih ketat dari mock untuk materi yang sudah dipelajari, dan mock tidak diubah. Alasan: progres dan nilai mahasiswa tidak boleh hilang diam-diam.
- Penerbitan ulang setelah draf dan penilaian ulang mengirim notifikasi lagi, sama dengan mock. Notifikasi e-learning dari server memakai payload.title sebagai isi. Alasan: mahasiswa perlu tahu item mana yang terbit atau dinilai, dan klien sudah menampilkan judul pada store demo.
- Tenggat dicek klien sebelum mengunggah lalu dicek lagi oleh submit_assignment dengan jam server. Pengumpulan yang sudah dinilai terkunci di server. Alasan: unggahan sia-sia dihindari, tetapi jam klien tidak dipercaya.
- Papan e-learning dimuat sekali sebagai LearningBoard lewat FutureProvider tanpa retry otomatis, dan beranda menyembunyikan baris e-learning bila gagal. Alasan: sama dengan surat, notifikasi dan UKT; halaman menyediakan Coba lagi.

## Stage 4 · UKT tahap transaksi lewat fungsi server · 17 Desember 2026

- Satu Edge Function payments dengan action info, start, check, cancel dan simulate, ditulis dengan fetch tanpa supabase-js. Alasan: runtime lokal tidak perlu mengunduh modul, dependensinya lebih sedikit, dan kunci service role tetap di server.
- Fungsi memeriksa sesi lewat Auth /auth/v1/user, bukan hanya tanda tangan JWT, lalu menuntut profil student aktif beserta baris students. Alasan: sesi yang sudah keluar atau akun yang dihapus ikut ditolak, dan syaratnya sama dengan RLS yang hanya mengenali profil aktif.
- Tidak ada migrasi baru. Alasan: grant service role di 20261216000005, yaitu insert kolom tertentu pada payments dan apply_verified_payment, sudah cukup. Timestamp cadangan 20261217120000 tidak dipakai.
- Jumlah selalu diambil dari tagihan. checkout_key dibuat klien per checkout. Kunci yang sama mengembalikan transaksi yang sama, sedangkan kunci yang sama untuk tagihan atau metode lain ditolak 409. Alasan: permintaan ulang aman tanpa membuat transaksi kedua.
- Transaksi menunggu yang masih hidup dipakai ulang walau metode yang diminta berbeda, sama dengan demo. Alasan: indeks unik hanya mengizinkan satu transaksi hidup per tagihan, jadi mahasiswa membatalkan dulu untuk ganti metode.
- Transaksi baru dijawab 201, sedangkan pakai ulang dan replay dijawab 200. Tagihan atau transaksi mahasiswa lain dijawab 404. Alasan: klien bisa mengenali transaksi baru, dan keberadaan data mahasiswa lain tidak terbuka.
- Kedaluwarsa dicatat secara malas saat start, check, cancel atau simulate, dengan kunci event tetap (expire:<id>, cancel:<id>, sandbox:<id>:<hasil>). Halaman meminta check saat hitung mundur habis atau saat dibuka dengan transaksi yang sudah lewat batas. Alasan: belum ada scheduler, dan kunci tetap membuat pengulangan idempoten lewat gateway_events.
- simulate hanya aktif bila env PAYMENT_SANDBOX=true di server, dari berkas env yang di-ignore Git. Setiap balasan memuat flag sandbox, dan aplikasi menampilkan tombol sandbox hanya bila server menyatakannya aktif. Alasan: klien tidak pernah bisa menyalakan sandbox, dan pengguna tidak melihat tombol yang pasti ditolak.
- gateway_reference simulasi berbentuk SIM-VA- atau SIM-QRIS- diikuti 20 digit, dan ditampilkan menggantikan UUID transaksi. Alasan: bentuknya jelas simulasi dan tidak bisa menerima uang.
- Aplikasi hanya mengirim ulang start, sekali dan dengan kunci yang sama, bila permintaan tidak mendapat balasan. Alasan: kunci membuat start aman diulang, sedangkan aksi lain diulang pengguna lewat tombol.
- Semua galat fungsi dipetakan ke PaymentIssue hanya dari status HTTP dan kode galat. 401 dan 404 menjadi forbidden, dan galat yang tidak dikenal menjadi unavailable. Alasan: UI tidak pernah menampilkan teks backend.
- Di mode demo, settle memanggil simulate mock. Alasan: perilaku demo tidak berubah.
- Halaman admin UKT tidak diubah. Alasan: bagian admin dikerjakan di branch stage-4-integration.
- Integrasi main (PR #7): konflik dokumen diselesaikan dengan bagian main utuh, lalu bagian unit ini sesudahnya. Alasan: riwayat main tetap terbaca apa adanya, dan unit ini tercatat sebagai bagian tersendiri.
- Provider UKT mengikuti main dan mengambil client dari supabaseClientProvider. Sebuah tes membuktikan repository transaksi memanggil fungsi lewat client itu. Alasan: client yang disuntikkan bisa diganti di tes dan hanya ada bila konfigurasi lokal sah, sehingga tidak ada jalan ke Supabase.instance.
- payments_txn_local.ps1 memakai Supabase CLI dari PATH dan baru memakai npx.cmd --no-install supabase bila tidak ada. Pola $root dan KAMPUSONE_TEST_FLUTTER mengikuti skrip main. Alasan: di mesin ini CLI terpasang lewat scoop sehingga npx gagal, sedangkan skrip milik main tidak diubah.
- Label bahasa Inggris payVa, payQris, payConfirm dan payReceipt kini memakai Simulated. payDemo, payVaHelp dan payQrHelp tetap menyebut demo. Alasan: keempat label pertama tampil juga di mode backend dan versi Indonesianya memakai simulasi, sedangkan tiga lainnya hanya tampil di mode demo dan versi Indonesianya juga menyebut demo.

## Stage 4 · Mode Supabase remote untuk hosting · 17 Desember 2026

Keputusan: aplikasi web yang di-hosting memakai project Supabase remote lewat mode `remote` yang harus dipilih eksplisit saat build. Mode ini hanya menerima `https://<ref>.supabase.co` dan key publik (publishable atau anon). Mode `local` tetap terkunci ke host lokal dan build non-release.
Alasan: aplikasi dikumpulkan dan di-hosting pada 17 Desember 2026, sedangkan kunci sebelumnya menolak semua build release. Pembatasan host dan key menjaga agar build tidak tersambung ke server lain atau membawa service role key. Pembayaran tetap simulasi sandbox (PAYMENT_SANDBOX=true) dan presensi memakai versi Wisnu yang sudah ada di main.
