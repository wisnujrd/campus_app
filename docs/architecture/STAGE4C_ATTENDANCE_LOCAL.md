# Stage 4C - Presensi Supabase lokal

## Menjalankan Web dosen dan Android mahasiswa

Siapkan Docker Desktop dan jalankan perintah berikut dari root workspace. Jika stack sudah berjalan, cukup terapkan migrasi. Gunakan skrip password hanya pada fixture sintetis lokal. Masukkan password sementara di prompt.

```powershell
$env:DO_NOT_TRACK = '1'
npx.cmd --no-install supabase start
npx.cmd --no-install supabase migration up --local
powershell.exe -File supabase/scripts/set_local_password.ps1
```

Di masing-masing terminal Flutter, buat argumen lokal berikut. Ganti path Flutter jika lokasi SDK berbeda.

```powershell
$flutter = 'D:\UMB\Semester 3\Pemrograman Mobile\flutter\bin\flutter.bat'
$status = npx.cmd --no-install supabase status -o json | ConvertFrom-Json
if ($status.API_URL -ne 'http://127.0.0.1:54321' -or $status.PUBLISHABLE_KEY -notmatch '^sb_publishable_') {
    throw 'Stack Supabase lokal belum siap.'
}
$defines = @(
    '--dart-define=SUPABASE_MODE=local'
    '--dart-define=SUPABASE_URL=http://127.0.0.1:54321'
    "--dart-define=SUPABASE_KEY=$($status.PUBLISHABLE_KEY)"
)
```

Terminal Web dosen

```powershell
& $flutter run -d chrome --web-hostname=127.0.0.1 --web-port=3000 @defines
```

Terminal Android, setelah mengaktifkan USB debugging dan menyetujui dialog izin pada HP

```powershell
$adb = 'D:\Android\Sdk\platform-tools\adb.exe'
& $adb devices
$device = Read-Host 'ID perangkat yang berstatus device'
& $adb -s $device reverse tcp:54321 tcp:54321
& $adb -s $device reverse --list
& $flutter run -d $device @defines
```

Kedua aplikasi memakai Supabase lokal yang sama. Port 54321 membawa HTTP dan WebSocket. Mode lokal memakai build debug. Untuk pengujian Web kamera/GPS, gunakan loopback atau HTTPS dengan izin browser. Plugin Android memakai izin kamera dan lokasi presisi yang sudah ada. Web scanner memakai decoder ZXing yang secara default dimuat dari CDN oleh mobile_scanner 7.1.3. Demo tetap memakai `--dart-define=DEMO_MODE=true`.

## Fixture dan uji fisik

Gunakan dosen `stage3-4@kampusone.invalid` dan mahasiswa `stage3-1@kampusone.invalid`; keduanya berada di kelas ID berakhiran `031`. Mahasiswa `stage3-2@kampusone.invalid` juga mengikuti kelas tersebut. Dosen `stage3-5@kampusone.invalid` tidak mengampu kelas 031. Gunakan pertemuan baru, misalnya 8 pada fixture bersih, karena pertemuan 7 sudah punya presensi seed.

- [ ] Sambungkan HP Xiaomi Android 14. Periksa ADB Reverse, lalu login pada Web dan HP dengan akun masing-masing.
- [ ] Dari Web dosen, buka kelas 031 dan pertemuan baru. Masukkan koordinat nyata ruang kelas dari perangkat yang memiliki lokasi presisi. Mulai dari radius 100 m dan durasi sekitar 5 menit. Jika lokasi laptop meleset, masukkan pusat ruangan secara manual.
- [ ] Proyeksikan QR. Gunakan F11 di Chrome untuk fullscreen browser bila diperlukan. Periksa ukuran, ketajaman, nama mata kuliah, timer QR, timer sesi, pergantian kode setelah 30 detik, dan tombol keluar atau Esc tanpa menutup sesi.
- [ ] Pada HP, konfirmasi sesi muncul otomatis. Aktifkan kamera dan lokasi presisi, pindai setelah QR berganti, lalu cek konfirmasi dan perubahan roster Web tanpa refresh.
- [ ] Pindai ulang dengan mahasiswa yang sama. Periksa hanya ada satu catatan per pertemuan. Coba QR lama, kelas yang tidak diikuti, lokasi di luar radius dan izin kamera/lokasi yang ditolak. Untuk uji luar radius, gunakan mahasiswa yang belum mencatat presensi pada pertemuan itu.
- [ ] Tutup sesi dari Web dan periksa sesi hilang dari daftar aktif tanpa refresh. Buka ulang browser dan aplikasi, lalu verifikasi riwayat dosen dan mahasiswa yang bersangkutan.
- [ ] Putuskan koneksi sementara, sambungkan kembali, dan periksa pembaruan serta pergantian akun tanpa membawa data kelas akun sebelumnya.

## Kebijakan sementara dan cakupan

Server mengizinkan satu sesi aktif per kelas. Pertemuan 1-16, durasi backend 1-180 menit, radius 1-10.000 m dan ambang akurasi bawaan 50 m. RPC menerima ambang akurasi sesi dalam rentang 1-100 m; form memakai default server. Sampel boleh berumur hingga 45 detik dan maksimum 5 detik di masa depan terhadap jam server. QR berlaku pada slot server 30 detik dan berakhir saat sesi ditutup atau kedaluwarsa. Pindai kode yang baru tampil jika GPS lambat dan slot habis. Percobaan ulang membutuhkan QR yang masih berlaku. Pusat dan radius perlu dipilih sesuai kondisi ruang dan GPS; batas tersebut merupakan kebijakan pengujian.

Geofence memvalidasi koordinat, jarak, akurasi dan timestamp yang dilaporkan klien. Browser/OS dapat memberikan posisi yang kurang akurat, dan perangkat yang dimodifikasi dapat memalsukan sampel. QR bisa diteruskan selama slot masih aktif. HMAC dan RLS menjaga token serta otorisasi backend, sementara pembuktian lokasi terhadap perangkat yang tidak dipercaya memerlukan kontrol tambahan. Scope ini menggunakan Supabase lokal dan belum mendapat penerimaan fisik.

## Stage 4C-R
Jalankan skrip password fixture bila dibutuhkan dengan powershell.exe -NoProfile -ExecutionPolicy Bypass -File supabase/scripts/set_local_password.ps1. Uji admin memakai akun seed stage3-6@kampusone.invalid. Tentukan tanggal mulai dalam semester yang dipilih. Untuk uji presensi, pilih satu pertemuan dengan tanggal hari ini atau sebelumnya. Gunakan jadwal yang tidak bentrok, prodi dan periode KRS yang dapat dipakai fixture, serta persetujuan admin resmi untuk enrollment. Pilih pertemuan dari menu Jadwal sebelum menggunakan proyektor. Tutup dan buka lagi pertemuan yang sama lalu uji QR lama dan mahasiswa yang belum hadir. Kelas seed lama dapat memiliki pertemuan dengan tanggal kosong; gunakan kelas baru untuk alur fisik.

### Menyiapkan enrollment untuk pengujian fisik R
Dua mahasiswa seed pada semester aktif bisa sudah memiliki KRS berstatus approved. Untuk alur KRS kelas baru, admin dapat membuat dua akun mahasiswa uji lewat menu pengguna dengan prodi yang sesuai. Jalankan npx.cmd --no-install supabase functions serve campus-accounts di terminal terpisah untuk provisioning. Gunakan password uji yang ditentukan saat membuat akun. Buat kelas dengan kapasitas minimal dua, ajukan ke dosen, simulasikan penolakan dan konfirmasi ulang, lalu terima. Kedua mahasiswa mengajukan KRS dan admin menyetujui sebelum memulai presensi. Siswa pertama hadir sebelum sesi ditutup, siswa kedua hadir setelah sesi dibuka kembali. Uji QR sesi pertama dan pastikan satu catatan per mahasiswa per pertemuan. Hindari mengubah status KRS atau enrollment lama untuk menyiapkan demo.

### Alur admin setelah Completion
Masuk ke Master Akademik dan pilih Kelas. Buat kelas dari tombol utama. Langkah Informasi kelas dan Jadwal menyimpan input ketika kembali dari Rencana pertemuan. Periksa tanggal dan isi topik pada kartu pertemuan lalu tinjau sebelum menyimpan. Setelah tersimpan, gunakan tindakan penugasan pada pesan berhasil atau buka kembali kelas dari daftar. Daftar kandidat menandai akun nonaktif dan konflik; server memeriksa ulang saat proposal dibuat. Untuk pertemuan lama tanpa tanggal, daftar menampilkan pesan jadwal belum ditetapkan.
