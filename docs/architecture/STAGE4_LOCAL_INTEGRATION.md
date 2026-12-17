# Stage 4A dan 4B · Integrasi lokal

## Menjalankan aplikasi

`flutter run -d chrome --dart-define=DEMO_MODE=true` memakai seluruh fitur simulasi. Untuk backend lokal, siapkan Docker dan CLI sesuai [panduan lokal](../database/SUPABASE_LOCAL_DEVELOPMENT.md). Terapkan migrasi lokal, lalu jalankan Edge Function pada terminal terpisah.

```powershell
$env:DO_NOT_TRACK = '1'
npx.cmd --no-install supabase migration up
npx.cmd --no-install supabase functions serve campus-accounts
```

Konfigurasi berikut mengambil publishable key dari CLI tanpa mencetaknya. Jalankan dari terminal lain.

```powershell
$status = (npx.cmd --no-install supabase status -o json | Out-String) | ConvertFrom-Json
$publicKey = "--dart-define=SUPABASE_KEY=$($status.PUBLISHABLE_KEY)"
flutter run -d chrome --web-port=3000 --dart-define=SUPABASE_MODE=local --dart-define=SUPABASE_URL=http://127.0.0.1:54321 $publicKey
# Android emulator. Pilih ID emulator dari flutter devices.
$emulatorId = 'emulator-5554'
flutter run -d $emulatorId --dart-define=SUPABASE_MODE=local --dart-define=SUPABASE_URL=http://10.0.2.2:54321 $publicKey
```

Untuk Android fisik, gunakan jalur development yang disetujui seperti port forwarding USB ke loopback. Port binding dan firewall perlu persetujuan terpisah. Mode local tersedia untuk build debug; remote disiapkan sebagai mode terpisah dan belum diterima. Konfigurasi invalid menonaktifkan login dan menampilkan pesan lokal. Client menggunakan key publik. Hindari memasukkan service key ke dart-define karena argumen tersebut dapat menjadi bagian dari bundle.

## Akun dan sesi

Supabase Flutter menyediakan penyimpanan sesi dan refresh. Riverpod memetakan Auth UID ke `profiles`, lalu ke `students` atau `lecturers` melalui PostgREST/RLS. Profil nonaktif atau tidak valid menutup akses aplikasi. Logout menghapus state aplikasi dan menjalankan logout SDK. RLS tetap memeriksa status profil pada setiap operasi. Penyimpanan sesi browser dan error jaringan bergantung pada platform; uji tekan ulang melalui situs lokal dicatat terpisah. [Auth events Flutter](https://supabase.com/docs/reference/dart/auth-onauthstatechange)

Edge `campus-accounts` memverifikasi bearer token pada GoTrue, membaca admin aktif melalui RLS, memvalidasi payload, lalu memakai Auth Admin serta RPC service-only. Origin default Web dibatasi ke loopback port 3000. Atur `KAMPUSONE_WEB_ORIGINS` di lingkungan Edge jika port pengembangan berbeda. Admin boleh membuat, mengedit nama/prodi/identitas dan tahun masuk, serta mengubah status mahasiswa/dosen. Email login ditetapkan saat provisioning. Password awal minimal 12 karakter dan hanya masuk ke GoTrue. Perubahan role, email, password, dan penghapusan histori melalui UI ini berada di luar cakupan.

Provisioning profile dan identitas akademik atomik di SQL. Jika Auth berhasil tetapi SQL gagal, pengguna tetap tanpa akses domain. Metadata server mencatat request ID dan aktor. Ulangi dari dialog yang sama dengan email yang sama setelah validasi diperbaiki. Jika dialog sudah hilang, rekonsiliasi akun tanpa profil lewat operator Auth lokal. Periksa identitas dan histori sebelum membatalkan akun yatim; jangan hapus akun berprofil. Audit mencatat mutasi sukses tanpa password.

Seed menyediakan admin sintetis `stage3-6@kampusone.invalid` tanpa password. Untuk uji manual, set password sementara dan konfirmasi email melalui Auth Admin lokal untuk UUID seed berakhiran 006, lalu login dan buat akun mahasiswa/dosen dari menu pengguna. Pada stack fixture, jalankan suite otomatis untuk provisioning, pengujian serta cleanup terisolasi tanpa password persisten.

## Akademik

| Area | Implementasi |
| --- | --- |
| Akun | AccountRepository, Edge campus-accounts, RLS dan audit |
| Master | SupabaseAcademicAdminRepository dan RPC write_academic_master / write_academic_relation. FK menjaga histori; periksa kuota, jadwal dan siklus prasyarat. |
| KRS | SupabaseAcademicRepository, RPC change_my_study_plan dan decide_study_plan. Katalog aktif bisa dibaca sebelum draft. Roster dan detail pribadi tetap scoped. |
| Jadwal dan roster | Enrollment → kelas/jadwal/ruang, penugasan → jadwal dan roster dosen. Waktu tampilan Asia/Jakarta. Refresh query mengambil perubahan lintas peran. |
| Nilai | SupabaseLecturerRepository, RPC change_class_grades dan publish_verified_grades. Server menyimpan skor berbobot dan mutu. Flutter menggunakan mutu tersimpan × SKS untuk IPS/IPK. |
| Dashboard | Query scoped untuk mahasiswa, dosen dan admin. Statistik fitur lanjutan tidak dibaca dari store demo. |
| Belum terintegrasi | Presensi, E-Learning, Storage aplikasi, UKT, surat, Notification Center, Realtime. Data dan event SQL akademik tersimpan; UI dan subscription notifikasi menyusul. |

`academic_policies` menyimpan batas SKS dan periode KRS serta ambang simulasi per semester. Admin dapat memakai RPC `set_academic_policy` dan `set_grade_scale`. Default 9 SKS, periode terbuka jika tanggal tidak ditetapkan, lulus 60, A mulai 85 dan A− mulai 80. Bobot kelas baru memakai 30/30/40 yang dapat diubah dosen sebelum publikasi. KRS menyimpan batas saat draft dibuat dan nilai tersimpan sejak publikasi. Aturan ini hanya untuk simulasi KampusOne. Lihat [keputusan proyek](../DECISIONS.md).

## Pengujian

Jalankan perintah ini saat stack dan Edge Function lokal tersedia. Runner membuat akun acak, menjalankan HTTP dan Flutter VM, kemudian membersihkan hanya fixture yang dibentuknya.

```powershell
node supabase/tests/stage4_accounts.cjs (Get-Command flutter.bat).Source --academic
```

Jika Flutter belum ada di PATH, gunakan path absolut bin/flutter.bat dari SDK. Untuk smoke Chrome, build Web lokal dengan `--no-web-resources-cdn --output=build/web_supabase_local`, lalu tambahkan `--browser` ke perintah runner. Runner membuka port loopback 3000, memakai profil Chrome temporer, menjalankan reload, route guard dan gangguan jaringan, lalu membersihkan fixture.

Uji manual menelusuri pembuatan akun, penawaran sebelum draft, submit KRS, keputusan admin, refresh jadwal dan roster, input nilai, publikasi, buka ulang browser, ganti akun, dan simulasi backend offline. Catat hasil browser dan perangkat fisik terpisah dari uji HTTP dan Flutter VM. Pengujian Stage 3 memakai runner native existing, sedangkan PGlite menyediakan regresi SQL terisolasi.

## Android fisik melalui ADB Reverse

Sambungkan HP melalui USB debugging dan pastikan adb devices menampilkan perangkat yang diotorisasi. Jalankan adb -s ID_PERANGKAT reverse tcp:54321 tcp:54321. Pada build Flutter Android debug gunakan SUPABASE_URL=http://127.0.0.1:54321, SUPABASE_MODE=local dan key publik seperti konfigurasi Web. Gunakan alias 10.0.2.2 untuk emulator. Kebijakan cleartext hanya di manifest debug, untuk loopback dan alias emulator.


## Integrasi PR #3-#6

Notifikasi, surat, dan UKT baca saja sekarang menerima client Supabase yang sama dengan akademik. Route yang tertunda memakai NotConnectedView. Demo tetap memakai repository mock. Lihat matriks fitur untuk batas surat, pembayaran, dan Realtime.

## Stage 4C
Presensi kini tersambung ke Supabase lokal. Lihat [panduan presensi, proyektor, ADB Reverse dan uji fisik](STAGE4C_ATTENDANCE_LOCAL.md).

## Stage 4D
E-Learning lokal dan pembagian kelas tersedia melalui [panduan Stage 4D](STAGE4D_ELEARNING_LOCAL.md). Jalankan campus-accounts dan campus-learning-files untuk skenario lengkap.
