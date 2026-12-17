# Audit KampusOne · 15 Desember 2026

**Rekomendasi sementara: tunda implementasi 2D.** Fondasi dapat dipakai untuk demo terbatas. Alur KRS belum aman untuk beberapa mahasiswa dan hak mutasi belum mengikuti identitas secara konsisten.

## Batas dan bukti

Baseline main a8f4a2b. Acuan utama docs/PROJECT_INSTRUCTIONS.txt dan docs/STAGE_02_INSTRUCTIONS.txt tersedia saat audit berlangsung dan telah dibaca. Keduanya rekonstruksi. Pembanding tambahan berupa ketiga STAGE_*README.md, kode dan tes. README 2B dan 2C hanya mencakup bagian 1. ERD konseptual dapat dibandingkan, sedangkan skema fisik, PK/FK, kardinalitas rinci, RLS dan referensi visual asli belum tersedia.

### Pemetaan ERD konseptual terhadap shared/models dan shared/mock

| Kelompok acuan | Representasi dan gap |
|---|---|
| profiles, roles, user_roles, students, lecturers | Profile, enum UserRole dan map satu role per profil, Student dan Lecturer. Belum ada pengelolaan akun aktif/nonaktif. |
| study_programs, academic_years, semesters, courses | Course ada. Prodi dan semester berupa ID/konstanta, tahun akademik belum menjadi master. |
| course_classes, class_schedules | CourseClass, ClassSchedule, ClassLecturer dan metadata classInfo terpisah. Ruang berupa kode. Prasyarat berupa kode tunggal. |
| study_plans, study_plan_items, study_plan_approvals, class_enrollments | StudyPlan, StudyPlanItem dan ClassEnrollment tersedia. Status historis berbeda dari log keputusan. Belum ada approval atau pembuatan enrollment lewat aksi admin. |
| grade_components, grades, final_grades | GradeComponent, Grade, FinalGrade. Integrasi publikasi terbukti pada satu kelas. |
| bills, payments | Bill tersedia untuk ringkasan. Belum ada Payment atau perubahan status lintas halaman. |
| class_meetings, attendance_sessions, attendance_records | Belum ada model maupun alur sesi dan rekap. |
| learning_materials, learning_progress, notifications, announcements | Belum ada store relasional. Teks materi dashboard tetap. |

Nama tabel tambahan untuk fakultas, kurikulum, ruang, tugas, submission, surat, prasyarat dan preferensi belum disepakati. Jangan menurunkan migrasi dari tabel audit.

### Selisih terhadap instruksi Stage 2

- 2A sesuai pola demo eksplisit tanpa registrasi publik. Referensi akun ada di README lama. Pembuatan akun mock berada di 2D. Identitas profil masih membaca mock langsung melalui provider dan validasi KRS sebagian bergantung pada halaman.
- 2B dashboard belum memuat seluruh target seperti NIM, IPS, status KRS, deadline dan pengumuman. KRS memiliki pencarian, filter wajib/pilihan, informasi kelas, tambah/hapus dan riwayat status, tetapi semester 6 ditulis tetap. Label lima status tidak membuktikan transisi admin. Nilai menyediakan tren, IPS/IPK dan KHS. Profil dan pengaturan dasar belum meliputi foto dan preferensi notifikasi lengkap.
- 2B/2C belum memenuhi alur QR 30 detik, geofence, pencegahan presensi ganda, rekap, materi pertemuan 1–16, progres, tugas dan feedback. Dashboard dosen belum terhubung ke sesi aktif dan tugas belum dinilai. Simulasi VA/QRIS, cicilan, checkout, riwayat surat dan status baca juga belum ada.
- 2E belum dapat diterima secara menyeluruh. Verifikasi state loading, kosong, error, sukses, disabled, konfirmasi dan refresh untuk tiap alur. Perintah format massal dan regenerasi manual tidak dijalankan agar source tetap utuh.

### Lingkungan dan pengujian

Flutter stable 3.35.4, Dart 3.9.2 sesuai pubspec SDK ^3.9.2 dan batas lock Flutter >=3.35.0. Lock memuat flutter_riverpod 3.3.2, go_router 17.2.3, google_fonts 8.1.0, supabase_flutter 2.18.5 dan intl 0.20.2 (constraint langsung any). Pemeriksaan menggunakan dependency tersedia, tanpa upgrade, resolusi instalasi bersih atau audit advisori.

| Perintah | Bukti |
|---|---|
| flutter analyze --no-pub | Exit 0, tidak ada temuan |
| flutter test --no-pub -r expanded | Exit 0, 5/5 lulus |
| flutter build web --no-pub | Exit 0, build/web, Wasm dry run berhasil. Build standar tanpa demo |
| flutter build apk --debug --no-pub | Exit 0, app-debug.apk terbentuk setelah 262,5 detik assembleDebug. Kotlin melaporkan Daemon compilation failed dan stack cache incremental. Periksa pengulangan pada build berikutnya. |
| Perbandingan kunci ARB nonmetadata | 113 ID dan 113 EN, tanpa selisih nama |

Tidak ada testWidgets meskipun nama file widget_test.dart. integration_test hanya .gitkeep. Tidak ada uji interaktif browser, perangkat, aksesibilitas, backend, APK release atau penerimaan pengguna pada audit ini.

## Klasifikasi berdasarkan lingkup bukti

| Kondisi | Cakupan yang dinilai |
|---|---|
| Selesai dan terverifikasi | Dalam batas tes unit widget_test.dart, empat kasus guard, kredensial mahasiswa valid/salah dan ringkasan 96 SKS, IPK sekitar 3,82, semester 5. stage_02b_test.dart memeriksa empat alasan penolakan, submit, kunci dan tiga enrollment. stage_02c_test.dart memeriksa enam peserta, bobot tidak valid, skor 120, publikasi tidak lengkap, hasil IF501, 33 nilai, 99 SKS dan penolakan publikasi ulang. |
| Sudah diimplementasikan tetapi belum diuji | UI login/logout, profil, bahasa, tema, shell, beranda kedua peran, ringkasan akademik, filter semester nilai, jadwal harian/mingguan Senin–Jumat, pencarian dan tab detail kelas, dialog nilai serta perilaku setelah navigasi. |
| Berfungsi dalam mode simulasi | Auth berbasis daftar akun, data KRS, ringkasan, input dan publikasi nilai lintas repository menggunakan objek memori yang sama. Tes tidak melakukan pergantian sesi lewat UI. |
| Belum lengkap | 2B/2C secara keseluruhan, detail komponen nilai mahasiswa, perubahan komponen dosen terbatas pada bobot, beranda memakai judul materi tetap dan tautan ke placeholder. Supabase hanya bootstrap. |
| Bermasalah | Pemilihan KRS, isolasi data, sumber jumlah peserta dan ketahanan terhadap data kosong. Lihat P1 dan P2. |
| Belum diimplementasikan | Dashboard dan proses bisnis admin, persetujuan KRS, Auth nyata/reset, presensi/QR/rekap, UKT operasional, e-learning, materi, tugas/submission/feedback, surat dan notifikasi. Route assessment, discussion, thesis, portfolio dan intelligence masih placeholder. |

## Arsitektur dan aliran data

- lib/main.dart menginisialisasi Supabase bila kedua define terisi, kemudian ProviderScope. lib/app.dart memakai MaterialApp.router, delegasi lokalisasi, tema dan locale Riverpod. lib/core memuat konfigurasi, router, token dan formatter. lib/shared memuat shell, widget, entitas, provider dan seed. lib/features memisahkan halaman dan logika per fitur, beberapa direktori baru kerangka.
- shared/models/entities.dart menghubungkan Profile ke Student/Lecturer. Jalur akademik adalah StudyPlan → StudyPlanItem → CourseClass → Course dan ClassSchedule. ClassEnrollment menunjuk item. Grade menghubungkan enrollment dan komponen, FinalGrade menyimpan hasil. ClassLecturer memetakan pengajar. Ini rekonstruksi kode, belum validasi ERD.
- shared/providers/app_providers.dart menyimpan role sebagai state dan profileId di notifier. GoRouter dibangun ulang saat role berubah. core/router/app_router.dart memeriksa path persis terhadap nav_items.dart. Pengguna tanpa sesi diarahkan ke login, peran terlarang ke unauthorized. Hanya mahasiswa mendapat halaman khusus di schedule, grades, academic dan study-plan. Dosen mendapatkan dashboard dan classes. Detail kelas memakai Navigator.push tanpa URL tersendiri. Admin mendapat profil/pengaturan dan placeholder, termasuk dashboard.
- AcademicNotifier memuat ulang setelah mutasi. LecturerNotifier.run memuat ulang kelas dan menginvalidasi academicProvider serta studentSummaryProvider. Ini mendukung pembacaan ulang nilai. Tes langsung memanggil repository, sehingga pembaruan cache UI dan IPK sesudah publikasi belum dibuktikan.
- Tema di core/theme menggunakan Plus Jakarta Sans, token warna, radius dan spasi. shared/layouts/app_shell.dart beralih dari navigasi bawah ke sidebar pada 600 px dan mendukung ekspansi pada 1024 px. Ada LayoutBuilder dan widget bersama, juga warna putih langsung di kedua dashboard. Belum ada bukti visual overflow atau paritas desain.

## Prioritas dan tindak lanjut

P1 berpengaruh pada landasan Admin atau rilis. P2 menimbulkan risiko kebenaran data atau pengalaman pengguna. P3 terkait pemeliharaan. Temuan berikut berasal dari inspeksi statis kecuali dinyatakan diuji.

### P1

1. **Cakupan dan kontrak data.** Pakai ERD konseptual di atas untuk simulasi. Tetapkan prioritas gap 2B/2C bersama pengguna sebelum 2D. Verifikasi skema fisik sebelum Stage 3.
2. **Salah sasaran KRS dan jadwal saat data diperluas.** features/academic/repositories/academic_repository.dart memilih _plan berdasarkan semester saja, sedangkan _mine dan history memakai st-1. academicProvider tidak bergantung sesi. dashboard_repository.dart mengambil jadwal dari seluruh enrollment. Uji dua mahasiswa satu semester dengan urutan data dibalik, filter identitas dan semester pada setiap pembacaan serta mutasi. Pastikan logout tidak menyisakan tampilan akun sebelumnya.
3. **Integritas mutasi.** study_plan_page.dart memanggil krsIssue dan mencegah submit kosong, tetapi setPlanned dan submitPlan hanya menjaga status edit. Pemanggilan langsung dapat melewati aturan. lecturer_repository.dart memfilter kelas saat load, sedangkan saveWeights, setScore dan publish tidak memeriksa kepemilikan dosen. ID komponen tidak dipastikan milik kelas yang sama. Tambahkan validasi atomik dan tes negatif sebelum memperluas akses. Ini risiko lapisan mock, bukan bukti akses ke data remote.
4. **Blokir rilis nyata.** app_config.dart menonaktifkan demo saat release. login_page.dart menonaktifkan submit di luar demo dan provider non-demo melempar StateError. supabase/migrations dan functions kosong kecuali .gitkeep. Belum ada bukti skema, Auth, RLS atau transaksi server di repo. Pisahkan kesiapan demo dari produksi. Verifikasi satu peran hanya dapat membaca dan mengubah data yang berhak diakses sebelum rilis. Tidak memeriksa atau mengubah remote.

### P2

- shared/mock/mock_database.dart mencatat filled 32 untuk IF501 sedangkan roster tes enam peserta. Jadikan kuota dan roster konsisten atau tandai seed parsial. AcademicRepository.load menyaring enrollment dengan keberadaan classInfo tanpa semester aktif eksplisit. Uji transisi semester dan pastikan pengajuan tidak membuat enrollment sebelum persetujuan sesuai aturan yang disepakati.
- Dashboard menggunakan firstWhere tanpa fallback untuk jadwal hari ini dan tagihan belum dibayar. Hari kosong atau tagihan lunas dapat menggagalkan seluruh ringkasan. Uji dua kondisi itu dan beberapa jadwal termasuk kelas yang sudah berakhir.
- FinalGrade.gradePoint memetakan semua skor di bawah 80 ke 3,0/B. study_plan_page menganggap semua kode bernilai sudah lulus dan dashboard menghitung seluruh SKS. Konfirmasi batas lulus sebelum memakai hasil untuk prasyarat. Validasi rentang skor juga perlu menolak NaN secara eksplisit. Uji 0, 100, nilai nonfinite dan bobot parsial.
- nav_items mengizinkan lebih banyak tujuan daripada implementasi switch router. Uji matriks peran × URL termasuk reload dan back di Web. Uji lebar 360, 599/600, 1023/1024 dan 1440 px, teks besar, tema gelap, dialog nilai dan menu sekunder. Periksa judul materi tetap serta nama komponen Indonesia saat EN. Kunci ARB setara belum menjamin kualitas terjemahan.
- config.json diabaikan Git dan config.example.json terlacak. Nilai rahasia tidak disalin. Gunakan hanya kunci publik klien, verifikasi jenis kunci sebelum distribusi. android/app/build.gradle.kts masih memakai com.example.campus_app dan signing debug untuk release. Jangan distribusikan sebagai produksi.

### P3

- _classOf diduplikasi di repository akademik dan dosen. Dashboard mengulang penelusuran relasi dan perhitungan IPK. Setelah disetujui, satukan pemetaan dengan tes regresi. Hindari ketergantungan langsung MockLecturerRepository ke MockAcademicRepository saat migrasi.
- Git awal main...origin/main bersih terhadap referensi lokal tanpa fetch. lib_stage_02b.zip dan android/build/reports/problems/problems-report.html terlacak. Evaluasi pengarsipan dan ignore terpisah. Peringatan LF/CRLF saat git diff juga menyebut pubspec.lock. Tidak ada penghapusan atau normalisasi dalam audit.

## Kriteria melanjutkan

Setelah persetujuan pengguna, prioritaskan tes isolasi dua mahasiswa, dua dosen dan KRS tidak valid. Uji mahasiswa mengajukan → admin memutuskan → hanya approval menghasilkan enrollment tepat sekali → jadwal, kelas dan kuota konsisten tanpa perubahan pada akun lain. Uji juga revisi dan penolakan. Backend produksi di luar Stage 2.

## Tindak lanjut 2R-1
Temuan di atas adalah baseline a8f4a2b sebelum remediasi. Lihat PROJECT_PROGRESS dan HANDOFF untuk hasil terbaru P1 nomor 2–3, konsistensi peserta, dashboard kosong dan kelulusan. P1 nomor 4 tetap menjadi lingkup integrasi produksi.

## Tindak lanjut Stage 2R-2B
Gap UKT mahasiswa ditangani dalam mode demo. Bundle lokal menghubungkan tagihan dan transaksi dari store yang sama. VA dan QRIS menggunakan instruksi serta kontrol demo. Persistensi server, webhook, sandbox gateway dan pemantauan admin tetap menjadi pekerjaan berikutnya.

### Regresi bukti UKT
Benturan PageStorage pada detail transaksi menyebabkan cast bool ke double? di ScrollPosition.restoreScrollOffset. Kunci turunan pada SelectableText memisahkan data layout dari state ExpansionTile. Data tagihan dan status transaksi tetap ditetapkan repository. Empat regresi gagal dengan versi lama dan lulus setelah perbaikan.

### Tindak lanjut 2R-2C
Daftar E-Learning baca saja telah dilengkapi alur materi, progres, tugas, kiriman, penilaian dan pengumuman per kelas dalam simulasi. Referensi backend untuk tugas dan Storage perlu direkonsiliasi terhadap ERD resmi. Lampiran demo dicatat sebagai metadata tanpa menyimpan isi file.

### Tindak lanjut 2R-2D
Surat Digital dan Notification Center tersedia dalam simulasi satu proses. Surat menggunakan workflow dan timeline, penerbitan admin demo dan pratinjau teks. Notifikasi dikirim dari mutasi repository yang tersedia dengan filter penerima dan deduplikasi. Tidak ada dokumen resmi, penyimpanan permanen, atau pengiriman lintas perangkat. Pemeriksaan manual E-Learning di browser dan perangkat fisik masih belum dikonfirmasi.

### Tindak lanjut 2R-2E
Gap prioritas yang ditangani meliputi profil akademik berdasarkan akun, agenda dosen tanpa kalender, status kelas pada jam selesai, semester KRS yang ditulis tetap dan ringkasan lintas modul. Data profil yang belum dimodelkan tetap tercatat sebagai gap. Lihat FEATURE_COMPLETENESS_MATRIX.md untuk status implementasi dan batas per fitur. Kartu mahasiswa digital dan ekspor dokumen akademik tidak ditetapkan dalam acuan yang tersedia.

### Tindak lanjut 2R-3 dan 2D
Sesi, otorisasi, dan event lintas role menggunakan satu store. UI admin sekarang menangani dashboard, data pengguna, master relasional, keputusan KRS, UKT, surat, monitoring dan pengumuman. Batas ERD konseptual tetap berlaku. Histori dan audit admin bersifat mock. KRS memakai semester penawaran demo, lalu jadwal mengikuti aktivasi semester. Uji fisik dan backend tetap terpisah. Lihat INTEGRATION_TEST_MATRIX.md dan FEATURE_COMPLETENESS_MATRIX.md.

## Audit Stage 2E dan Stage 3 · 16 Desember 2026

Stage 2E terverifikasi untuk simulasi lintas role otomatis. 58 tes, analyze dan build debug Web/APK lulus. Runtime Chrome headless tertahan CanvasKit 404. Uji interaktif Chrome dan perangkat masih pending.

Stage 3 terverifikasi parsial. Tujuh migrasi dan seed berjalan pada database PostgreSQL PGlite kosong dengan role/Auth/Storage stub. RLS, batas mutasi dan transaksi utama lulus. Prioritas sebelum integrasi adalah verifikasi Auth/PostgREST/Storage pada Supabase lokal serta contention KRS dua koneksi. Setelah itu, validasi skema fisik usulan dan kebijakan institusi sebelum penggunaan backend.

## Stage 3 Final Verification · Audit native

- Seed lokal awal gagal dari Admin Auth HTTP karena instance_id dan field timestamp tidak diisi. Fixture diperbaiki dengan instance lokal, timestamp, dan token kosong tanpa password. Tidak ada perubahan grant, RLS, migrasi atau tabel aplikasi.
- Parser tes awal menganggap RPC void selalu memiliki body JSON. HTTP 204 sekarang ditangani secara eksplisit.
- Verifikasi ulang berhasil untuk RLS, Auth, Storage dan contention. Pemeriksaan tidak menemukan eskalasi melalui payload role, RPC terbatas atau akses langsung Storage pada skenario yang diuji.
- Path pengiriman produksi seperti signature QR, data lokasi yang dapat dipercaya, endpoint otorisasi signed URL, gateway asli dan Realtime domain tetap Stage 4. Hasil perangkat fisik masih pending.

## Stage 4 · Audit integrasi

- SQL awal gagal mem-parsing CASE pada condition KRS. Dikoreksi sebelum migrasi diterapkan.
- Mahasiswa tanpa draft awalnya tidak menerima penawaran. RLS penawaran diperluas hanya untuk katalog semester aktif, tanpa akses ke roster maupun nilai pengguna lain.
- FK roster yang semula implisit ditambahkan untuk embedding PostgREST. Isi histori tetap dilindungi FK majemuk.
- Password awal memakai Auth, sementara kegagalan profil tidak memberikan akses akademik. Marker server mendukung retry dan rekonsiliasi. Status nonaktif diperiksa ulang pada RLS.
- Jadwal lintas peran memakai Asia/Jakarta. Override Android debug hanya untuk loopback dan alias emulator. Notifikasi akademik tersimpan pada SQL, sedangkan Realtime dan Notification Center UI menunggu tahap berikutnya.


## Audit setelah resolusi merge

Benturan kontrak Auth, fixture yang hanya memiliki profil, dan replay sesi ditangani di AuthRepository, provider, dan tes. RLS tetap membatasi akun nonaktif dan tanpa profil; keduanya mendapat pesan yang sama. Detail body autentikasi dan signed URL disembunyikan dari output assertion PowerShell.


## Integrasi PR #3-#6

PR #3 berisiko memblokir rute backend 4B bila guard diambil mentah. PR #4-#6 memakai singleton pada provider; integrasi menggantinya dengan supabaseClientProvider dan mengaktifkan rute yang benar. Mutasi surat tetap memakai RPC dan RLS. Batas query 100 notifikasi/UKT dan 200 surat perlu pagination apabila volume meningkat.

## Targeted audit Stage 4C pascamerge
Baseline PR #7 mempertahankan auth dan akademik, adapter notifikasi/surat/UKT, 15 migrasi, 148 tes reguler dan 16 opt-in. Presensi sebelumnya punya UI proyektor, kamera, GPS, demo dan tabel RLS. Pembukaan sesi dan QR masih mock; fungsi record_verified_attendance hanya mempercayai kontrak service role. Migrasi baru menambah kontrak backend, memakai constraint dan fungsi transaksi yang ada, dan memublikasikan dua tabel. Prioritas penerimaan: kamera, akurasi GPS dalam ruang, dan alur lintas perangkat fisik. Sinyal GPS masih berasal dari klien.

## Stage 4C-R
Penyebab awal: AttendancePage memilih nomor berikutnya dari laporan terakhir dan open_attendance membuat class_meetings saat sesi dibuka. Riwayat lama yang tidak memiliki tanggal akademik dipertahankan tanpa imputasi. Akses mutasi kelas melalui class_lecturers berpindah ke workflow penerimaan. Template mingguan legacy dipertahankan untuk kelas tanpa tanggal aktual. Uji GPS fisik tetap terpisah.

## Stage 4C-R Completion
Alur master lama mencampur field akademik dan waktu, lalu menutup form sebelum agenda selesai. Konteks kelas hilang saat memilih dosen. Aturan backend presensi dan KRS dari e02e1fd tetap menjadi baseline.

## Stage 4D
Sebelumnya rute backend ditahan dan demo menyimpan metadata file saja. Sekarang route backend membaca kelas resmi, pertemuan, materi, tugas, pengumuman dan progres melalui Supabase. Upload memakai byte aktual melalui Edge. Widget regression menemukan benturan PageStorage saat membuka materi; penggunaan SelectionArea menghilangkan scroll internal. Risiko operasional: URL bertanda tangan hidup hingga TTL, dan staged file tanpa referensi perlu housekeeping terkontrol.
