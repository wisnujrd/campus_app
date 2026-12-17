# Checklist penerimaan demo 2R-3 dan 2D

Mulai Web atau Android mode demo. Gunakan satu proses dan berganti akun melalui logout agar shared store tetap tersedia. Perangkat lain dan reload memiliki store tersendiri.

- [ ] Mahasiswa login, periksa profil, jadwal, pengaturan, bandingkan bahasa/tema dan logout. URL admin serta kelas dosen wajib ditolak.
- [ ] Dosen login, buka presensi IF501 dan mode proyektor. Periksa QR berubah 30 detik. Login mahasiswa tanpa reload, uji simulasi luar radius, dalam radius, lalu duplikasi. Login dosen dan periksa rekap.
- [ ] Dosen terbitkan materi dan tugas. Mahasiswa melihat notifikasi, menandai materi dipelajari, memilih lampiran dan mengumpulkan. Dosen memberi nilai dan feedback, lalu mahasiswa membuka hasil.
- [ ] Uji publikasi nilai akademik IF501, IPS/IPK dan penguncian nilai terbit.
- [ ] Coba UKT gagal, kedaluwarsa atau batal, lalu ulangi hingga berhasil. Periksa Dashboard, Akademik, notifikasi, riwayat dan bukti setelah kartu ditutup dan dibuka lagi.
- [ ] Mahasiswa ajukan surat. Admin cari pengajuan, minta revisi dengan catatan, setujui dan terbitkan setelah pengajuan ulang. Mahasiswa buka pratinjau dari notifikasi.
- [ ] Admin tambah mahasiswa dan dosen, uji duplikasi NIM/NIDN/email, ubah informasi dan nonaktifkan akun. Pastikan akun nonaktif ditolak saat mencoba login.
- [ ] Admin buat ruang, mata kuliah dan kelas dengan penugasan dosen. Coba bentrok hari/jam pada ruangan atau dosen. Uji penghapusan kelas yang sudah dipakai KRS.
- [ ] Mahasiswa ajukan KRS. Admin buka notifikasi, tinjau item dan total SKS, uji revisi/penolakan lalu approval pada pengajuan lain. Pastikan approval ulang ditolak. Aktifkan semester penawaran dan cek jadwal serta roster.
- [ ] Admin buat atau ubah tagihan. Mahasiswa memulai checkout, lalu cek perubahan nominal yang menyentuh transaksi lama ditolak dari admin.
- [ ] Admin tinjau sesi presensi dan peserta melalui Monitoring. Terbitkan pengumuman untuk satu peran saja dan periksa inbox dua peran. Tarik pengumuman dan buka rujukan lama.
- [ ] Telusuri sidebar desktop dan daftar kartu pada ponsel kecil, tema gelap dan ID/EN. Validasi keyboard, scroll, fokus dialog dan tombol kembali.
- [ ] Catat browser, versi APK, viewport dan hasil aktual. Pengujian kamera/GPS fisik, pemilih file, CanvasKit dan perangkat terpisah berbeda dari hasil tes VM.

## Sisa verifikasi setelah Stage 2E
- [ ] Di Chrome dengan build demo baru, uji login ketiga role, URL admin langsung, pergantian akun, bahasa dan tema.
- [ ] Pada Android fisik, buka QR dari proyektor, halangi izin kamera/lokasi, lalu ulangi dengan izin. Catat perbedaan dengan simulasi satu proses.
- [ ] Uji pemilih file E-Learning, surat dan notifikasi langsung di dua ukuran layar. Catat versi dan hasil setiap interaksi.
- [ ] Untuk UKT, pastikan bukti dapat dibuka ulang dan hanya transaksi sukses melunasi tagihan. Konfirmasi sebelumnya berlaku pada rilis yang diuji pengguna.

## Stage 3 · Verifikasi native lokal

- [ ] Reset stack lokal kosong, terapkan tujuh migrasi dan seed, jalankan native_smoke.sql.
- [ ] Jalankan persaingan dua transaksi pada kursi KRS terakhir sesuai runbook.
- [ ] Uji login lokal melalui Auth serta scope PostgreSQL lewat PostgREST untuk tiap role.
- [ ] Uji akses langsung bucket privat, signed URL, kedaluwarsa dan isolasi pemilik.
- [ ] Catat versi CLI/Docker/PostgreSQL, perintah, output dan hasil aktual.

## Stage 3 · Verifikasi native selesai

- [x] Reset eksplisit ke stack lokal loopback, tujuh migrasi dan seed, smoke dan suite constraint.
- [x] Kompetisi KRS, presensi dan pembayaran dengan dua koneksi serta pemeriksaan lock.
- [x] Auth lokal, token sesi, logout, PostgREST/RLS dan role.
- [x] Storage HTTP enam bucket, akses privat dan signed URL expiry.
- [x] Catat versi, hasil dan runbook pada matriks integrasi dan docs/database.
- [ ] Uji kamera dan geofence pada perangkat fisik saat integrasi.
- [ ] Verifikasi subscription dan otorisasi backend Stage 4 setelah disetujui.

Uji Chrome terarah terhadap checkout dan bukti pembayaran kembali tertahan pada loading. Pemeriksaan server runner mengembalikan HTTP 404 untuk canvaskit/chromium/canvaskit.js dan canvaskit.wasm. Runner dihentikan setelah diagnosis. Status uji browser terpisah dari suite Flutter VM dan build Web.

## Stage 4A dan 4B · Pemeriksaan manual

- [ ] Login melalui browser interaktif dengan akun lokal, lalu relaunch dan ganti akun. Bandingkan nama dan role dengan profil database.
- [ ] Buat mahasiswa dan dosen lewat Admin, edit profil, toggle status, lalu coba login dengan akun baru.
- [ ] Buat kelas dan jadwal, minta mahasiswa submit, putuskan KRS sebagai admin, refresh jadwal dan roster.
- [ ] Isi dan publikasikan nilai sebagai dosen. Periksa IPS/IPK, penolakan ubah setelah publikasi dan data ulang setelah reload.
- [ ] Hentikan backend hanya pada stack development yang dapat dibuang, periksa error dan retry, lalu hidupkan kembali.
- [ ] Uji emulator/perangkat Android dengan konfigurasi debug lokal. Kamera/GPS berada pada tahap berikutnya.

- [x] Smoke Chrome build Web dengan CanvasKit lokal, pemulihan sesi, guard rute admin dan putus/pulih koneksi API. Sesi diterbitkan GoTrue dari runner, sehingga login melalui formulir masih termasuk uji klik manual.


- [ ] Uji ulang Android fisik dengan ADB Reverse tcp:54321 ke tcp:54321 dan SUPABASE_URL loopback. ADB tidak melihat perangkat aktif selama resolusi.


## Integrasi PR #3-#6

Android fisik belum tersedia pada adb devices. Verifikasi klik manual mencakup pergantian akun di Notification Center, proses surat mahasiswa-admin, dan tagihan serta riwayat UKT. ADB Reverse tetap memakai 127.0.0.1:54321.

## Stage 4C
Gunakan [panduan Web, Android dan checklist perangkat fisik](architecture/STAGE4C_ATTENDANCE_LOCAL.md). Uji native dan build tidak menggantikan proyeksi QR, kamera dan lokasi pada HP.

## Stage 4C-R
Jalankan uji mulai dari kelas baru dan preview pertemuan, lalu pengajuan, penolakan, konfirmasi ulang, KRS dan enrollment. Pilih pertemuan dari jadwal dosen, proyeksikan QR, pindai dengan HP, tutup dan buka kembali pertemuan yang sama. Periksa QR lama ditolak, roster tetap berisi mahasiswa terdahulu, dan nomor pertemuan tidak bertambah.

## Uji Completion
Uji kembali dari Rencana pertemuan ke Jadwal, ubah jumlah atau jam, lalu periksa topik tetap tersimpan. Uji tanggal override, error semester, dan kandidat konflik yang dinonaktifkan. Setelah simpan, ajukan dari pesan berhasil atau dari kartu kelas.

## Stage 4D
Gunakan [panduan E-Learning lokal](architecture/STAGE4D_ELEARNING_LOCAL.md) untuk profil dosen/mahasiswa, draft, publikasi, file, tugas, feedback, dan uji Android fisik.
