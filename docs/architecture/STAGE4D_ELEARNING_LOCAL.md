# Stage 4D - E-Learning lokal

## Menjalankan dan menguji

Jalankan Supabase lokal dari root workspace. Gunakan npm.cmd/npx.cmd bila PowerShell memblokir shim skrip.

```powershell
$env:DO_NOT_TRACK = '1'
npx.cmd --no-install supabase start
npx.cmd --no-install supabase migration up --local
npx.cmd --no-install supabase functions serve
```

Terminal Edge harus menyajikan campus-accounts dan campus-learning-files. Jalankan Web pada port 3000 atau Android melalui ADB Reverse dengan publishable key sesuai [panduan lokal](STAGE4_LOCAL_INTEGRATION.md). URL yang diberikan kepada aplikasi harus merujuk ke stack lokal yang sama. Setting CORS default hanya menerima origin Web loopback port 3000. Untuk origin pengujian lain, sediakan file env lokal dengan KAMPUSONE_WEB_ORIGINS dan gunakan argumen --env-file ketika menyajikan Edge.

Gunakan admin lokal untuk membuat mahasiswa dan dosen uji. Dosen perlu menerima penugasan kelas. Mahasiswa perlu menyelesaikan enrollment lewat KRS. Untuk pengujian otomatis, runner berikut memprovisi akun dan kelas sementara dan membersihkannya setelah selesai.

```powershell
$flutter = 'D:\UMB\Semester 3\Pemrograman Mobile\flutter\bin\flutter.bat'
node supabase/tests/stage4_accounts.cjs $flutter --academic --learning
```

### Uji pengguna

1. Dosen membuka E-Learning dan memilih kelas. Di tab Materi, buat materi umum dan materi yang dikaitkan ke pertemuan. Topik admin tersedia pada bagian Rencana pembelajaran.
2. Pilih PDF, PNG/JPG, TXT, ZIP atau dokumen Office modern hingga 10 MiB. Simpan draft, login sebagai mahasiswa pada sesi terpisah dan pastikan draft belum terlihat.
3. Publikasikan. Mahasiswa membuka file, menandai materi selesai, lalu muat ulang untuk memeriksa progres. Tarik publikasi dan cek item tersembunyi tanpa menghapus histori.
4. Dosen membuat dan memublikasikan tugas dengan tenggat serta lampiran instruksi. Mahasiswa memilih file jawaban, mengirim, dan mengganti jawaban sebelum tenggat.
5. Dosen melihat roster, membuka lampiran pengumpulan, serta memberi nilai dan feedback. Mahasiswa memeriksa Notification Center, nilai, dan status penguncian revisi. Cocokkan bahwa nilai akademik tetap sama.
6. Publikasikan pengumuman dan buka dari Notification Center. Pastikan sesi mahasiswa lain tidak dapat membuka file privat milik pengumpul.
7. Pada Android fisik, pilih file dari perangkat, uji pembatalan pilihan, unggah, buka hasil unduhan dan periksa ADB Reverse. Chrome dengan viewport mobile adalah pengujian Web.

## Data, keamanan, dan batasan

- Backend memakai class_meetings, learning_materials, learning_progress, assignments, assignment_submissions, class_announcements dan attachment_objects. Materi dapat merujuk pertemuan secara opsional. Tugas dan pengumuman baru dapat berada di tingkat kelas.
- Materi dan tugas memakai tab kelas, status draft/publikasi serta tombol upload/download. Penampilan progres memerlukan tindakan eksplisit. Nilai tugas terpisah dari nilai akademik.
- Validasi file membatasi ukuran, ekstensi dan signature dasar. ZIP/Office dikenali dari signature arsip; pemeriksaan malware atau struktur internal Office berada di luar verifikasi lokal.
- campus-learning-files memverifikasi GoTrue lalu meminta otorisasi pada RPC autentikasi pengguna. Service key hanya digunakan di Edge untuk Storage. Bucket tetap privat. Signed URL 120 detik bergantung pada scope kelas dan referensi file aktif. URL yang telah diterbitkan bisa berlaku sampai kedaluwarsa.
- Edge menghapus object jika registrasi ditolak secara pasti. Hasil jaringan ambigu atau file yang telah diganti ditahan agar tidak merusak referensi. Staging yang tidak direferensikan tidak dapat ditandatangani untuk download; penghapusan berkala memerlukan workflow operasional. UI menampilkan status sibuk, dan percobaan simpan ulang memakai file staged yang masih dipegang editor.
- Pengumpulan dan penilaian mengambil lock pada tugas. Revisi ditolak setelah deadline atau penilaian. Instruksi, nilai maksimum, attachment dan publikasi dikunci setelah ada pengumpulan; tenggat boleh diperpanjang.
- Refresh UI setelah mutasi dan tombol muat ulang memakai snapshot scoped per sesi. Notification Center membaca notifikasi persisten; push perangkat belum termasuk. Demo tetap memakai repository dan penyimpanan simulasi sebelumnya.
