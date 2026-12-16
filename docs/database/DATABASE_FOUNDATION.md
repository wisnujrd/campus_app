# Stage 3 · Database Foundation

Skema kanonik ada di [migrations](../../supabase/migrations), [kamus data](DATA_DICTIONARY.md), dan [ERD fisik usulan](../erd/CAMPUSONE_ERD.md). Acuan institusi yang tersedia berupa ERD konseptual dan requirement rekonstruksi. Validasi kebijakan bisnis resmi diperlukan sebelum pengoperasian.

| Urutan | Migrasi | Cakupan |
| --- | --- | --- |
| 1 | identity_academics | Profil Auth, role, master data, jadwal, KRS, enrollment |
| 2 | campus_modules | Presensi, penilaian, pembelajaran, pembayaran, surat, notifikasi, audit |
| 3 | row_level_security | Grant eksplisit, scope per role, helper non-exposed |
| 4 | academic_transactions | Keputusan KRS, inbox dan penguncian nilai publikasi |
| 5 | verified_events | Settlement, presensi dan workflow surat |
| 6 | private_storage | Enam bucket privat dan batas akses |
| 7 | publication_and_submissions | Publikasi nilai atomik dan validasi pengumpulan tugas |

## Matriks akses

| Data | Mahasiswa aktif | Dosen aktif | Admin aktif | Anonymous |
| --- | --- | --- | --- | --- |
| Master akademik | Baca data referensi | Baca data referensi | Baca melalui scope admin | Ditolak |
| Profil dan keanggotaan | Milik sendiri | Diri dan mahasiswa terkait kelas sesuai policy | Baca melalui scope admin | Ditolak |
| KRS dan jadwal | KRS sendiri, penawaran aktif dan jadwal terkait | Kelas yang diampu | Monitor dan keputusan KRS | Ditolak |
| Presensi | Sesi kelas terdaftar, riwayat sendiri | Kelas yang diampu | Monitor | Ditolak |
| Nilai | Nilai sendiri setelah publikasi | Kelas yang diampu | Status publikasi kelas | Ditolak |
| Pembelajaran | Materi/tugas terbit di kelas terdaftar, pengumpulan sendiri | Kelas yang diampu | Akses langsung ditolak | Ditolak |
| Pembayaran | Tagihan dan transaksi sendiri | Ditolak | Baca melalui scope admin | Ditolak |
| Surat | Pengajuan, riwayat dan hasil sendiri | Ditolak | Baca dan jalankan workflow | Ditolak |
| Inbox | Milik sendiri | Milik sendiri | Milik sendiri | Ditolak |
| Gateway dan Storage objects | Melalui backend yang memeriksa akses | Melalui backend | Melalui backend | Ditolak |

Detail tiap tabel ditentukan oleh migrasi. Identitas dari auth.uid() diikat ke profiles.id. Role dan status akun diperiksa dari profil database. Provisioning Stage 4 harus menggunakan trusted backend yang menetapkan role dan membuat profil terkait secara konsisten, dengan rekonsiliasi bila pembuatan Auth berhasil tetapi transaksi profil gagal. Pemulihan password melalui alur Auth. Akun nonaktif diblokir RLS. Helper SECURITY DEFINER memakai search_path tetap, referensi terkualifikasi, dan izin eksekusi eksplisit. Schema private tidak diekspos melalui API. [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security) · [Auth profiles](https://supabase.com/docs/guides/auth/managing-user-data) · [Database functions](https://supabase.com/docs/guides/database/functions)

## Kontrak transaksi

- decide_study_plan memeriksa admin aktif, status KRS, prasyarat lulus, batas SKS, duplikasi, bentrok, dan kapasitas dalam satu transaksi. Enrollment, sejarah, dan notifikasi tercatat bersama. Penguncian tabel konservatif perlu evaluasi beban dan uji dua koneksi.
- mark_notifications_read hanya memperbarui inbox aktor. transition_letter memvalidasi aktor dan transisi serta mencatat sejarah, snapshot, penerbitan simulasi, dan notifikasi.
- apply_verified_payment memerlukan service role. Backend masa depan memverifikasi signature, provider reference, mata uang dan jumlah sebelum memanggil RPC. Event ID dipakai untuk idempotensi. Rekonsiliasi transaksi terlambat atau tidak cocok membutuhkan aturan operasional dan audit.
- record_verified_attendance memerlukan service role. Backend memverifikasi token QR yang ditandatangani dan slot 30 detik. SQL memvalidasi waktu server, enrollment, geofence dan keunikan. Kebijakan toleransi lokasi dan verifikasi perangkat masih perlu persetujuan.
- publish_verified_grades memerlukan service role serta identitas dosen pengampu. SQL menghitung nilai berbobot, menyimpan publikasi atomik, dan mengunci komponen serta nilai. Adapter membutuhkan pemetaan angka mutu serta kelulusan yang disetujui. Trigger pengumpulan memvalidasi scope, tenggat, pemilik lampiran, revisi dan pembekuan setelah penilaian.

## Storage

Bucket privat maksimum 10 MiB per objek. Gunakan ID opak dengan pola owner_uuid/entity_uuid/file_uuid. Bucket campus-avatars untuk JPEG/PNG/WebP, campus-materials untuk materi, campus-assignments untuk tugas, campus-submissions untuk hasil mahasiswa, campus-letter-input untuk dokumen pengajuan, serta campus-issued untuk PDF terbit. Backend Stage 4 memvalidasi role, penugasan/enrollment, kepemilikan, ukuran, MIME dan signature berkas, lalu membuat metadata attachment terikat scope. Batasi masa URL bertanda tangan dan otorisasi ulang tiap penerbitan. Siapkan kompensasi unggahan gagal, penghapusan melalui Storage API dan rekonsiliasi objek yatim. Metadata database dan objek Storage perlu cadangan terpisah. [Storage schema](https://supabase.com/docs/guides/storage/schema/design)

## Menjalankan pengujian

Pada workspace lokal dengan Docker, Supabase CLI dan psql, jalankan dari root. Verifikasi status menunjukkan stack lokal dan koneksi loopback sebelum memakai perintah reset. Reset menghapus database stack lokal yang bisa dibuang.

```powershell
supabase start
supabase status
supabase db reset --local
psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -v ON_ERROR_STOP=1 -f supabase/tests/native_smoke.sql
```

Tanpa psql di host, salin berkas ke kontainer lalu jalankan di sana. Reset sebelum tiap skrip yang mengubah data (HTTP dan contention), dan reset sekali lagi di akhir untuk menghapus password uji.

```powershell
docker cp supabase/tests/native_full.sql supabase_db_kampusone-local:/tmp/native_full.sql
docker exec supabase_db_kampusone-local psql -U postgres -d postgres -v ON_ERROR_STOP=1 -At -f /tmp/native_full.sql
powershell -File supabase/tests/native_http.ps1
supabase db reset --local
powershell -File supabase/tests/native_contention.ps1 -Outcome commit
supabase db reset --local
powershell -File supabase/tests/native_contention.ps1 -Outcome rollback
supabase db reset --local
```

Port bawaan 54321–54324 bentrok dengan stack Supabase lokal lain yang sedang berjalan. Hentikan stack itu dengan supabase stop --project-id nama-proyek (tanpa --no-backup) sebelum supabase start.

Seed lokal otomatis melalui config.toml. Seed memakai ID tetap, identitas sintetis .invalid dan fixture relasional tanpa password. Untuk menguji login HTTP lokal, provision akun sementara melalui Admin Auth lokal dari backend tepercaya, buat profil dan role yang relevan, lalu hapus fixture atau reset stack lokal. Gunakan password yang dibuat saat tes dan jangan simpan ke repository. [Local development](https://supabase.com/docs/guides/local-development/local-and-hosted-projects) · [Seed](https://supabase.com/docs/guides/local-development/seeding-your-database)

| Pemeriksaan | Hasil |
| --- | --- |
| Database kosong, tujuh migrasi, seed, constraint, FK majemuk | Lulus di PostgreSQL PGlite |
| RLS anon, mahasiswa, dosen, admin, akun nonaktif dan privilege escalation | Lulus di PGlite dengan role dan claim berbeda |
| KRS, presensi, pembayaran, publikasi, surat, pengumpulan dan inbox | Lulus dalam harness PGlite |
| Storage SQL, enam bucket dan blokir policy permisif | Lulus dengan stub Storage |
| Tujuh migrasi dan seed pada Supabase native (PostgreSQL 17) | Lulus melalui supabase start dan db reset --local |
| native_smoke.sql dan native_full.sql (padanan native harness PGlite) | Lulus pada stack native |
| Auth JWT HTTP, PostgREST, Storage HTTP dan signed URL | Lulus, 34 pemeriksaan native_http.ps1 |
| Persaingan dua transaksi | Lulus native_contention.ps1. Commit: B menunggu lock lalu class_full. Rollback: B memakai kursi. Roster +1 |

Harness Node memakai @electric-sql/pglite versi 0.3.15 sebagai dependency pengujian terisolasi dari Flutter. Instal pada direktori temporer di luar repo, arahkan KAMPUSONE_PGLITE ke direktori modul absolut, jalankan node supabase/tests/local_check.cjs. Harness menyertakan native_smoke.sql dengan stub auth.users, auth.uid(), Storage dan role. Untuk contention native, dua koneksi admin lokal bertransaksi pada rencana seed berakhiran 053 dan 054 untuk kursi terakhir kelas 034. Koneksi A melakukan keputusan approve dan menahan transaksi. Koneksi B mencoba approve lalu menunggu lock. Setelah A commit, B harus ditolak dan roster hanya bertambah satu. Ulangi dari seed segar dengan A rollback untuk memastikan B dapat menggunakan kursi.

## Migrasi dan pemulihan

Uji reset dari kosong dan pemutakhiran terhadap salinan staging terisolasi. Jalankan migrasi berurutan melalui riwayat CLI. Sebelum rollout yang disetujui, ambil backup data/skema/Storage dan latihan restore. Jika transaksi migrasi gagal, rollback transaksi dan cek riwayat sebelum retry. Untuk migrasi yang sudah diterapkan, gunakan perubahan korektif maju atau pemulihan dari backup teruji sesuai dampak dan RPO yang disepakati. Seed sintetis hanya untuk lokal dan fixture pengujian. Rencana integrasi ada di [mapping Stage 4](../architecture/SUPABASE_STAGE4_MAPPING.md).

## Config aplikasi untuk Supabase lokal

Setiap anggota memakai config.json sendiri. Berkas ini diabaikan Git. Setelah supabase start, jalankan perintah berikut di root proyek dengan PowerShell. Perintah ini hanya mengambil API_URL dan PUBLISHABLE_KEY dari supabase status, lalu menulis UTF-8 tanpa BOM. Secret key dan service role key tidak ikut ditulis.

```powershell
$s = (supabase status -o json 2>$null | Out-String) | ConvertFrom-Json; [IO.File]::WriteAllText("$PWD\config.json", (@{ SUPABASE_URL = $s.API_URL; SUPABASE_KEY = $s.PUBLISHABLE_KEY } | ConvertTo-Json))
```

127.0.0.1 hanya berlaku untuk Chrome dan Windows. Emulator Android memakai http://10.0.2.2:54321 dan perangkat fisik memakai IP LAN komputer. Tanpa DEMO_MODE, login sudah memakai Supabase Auth. Repository fitur selain Auth belum ada dan halamannya menampilkan galat sampai unit Stage 4 berikutnya. Untuk mencoba fitur lain, tetap pakai DEMO_MODE=true.

## Login ke Supabase lokal

User seed dibuat tanpa password. Jalankan `powershell -File supabase/scripts/set_local_password.ps1`, lalu ketik password uji. Skrip hanya mau berjalan terhadap 127.0.0.1, tidak mencetak password dan memasangnya ke enam akun stage3-1 sampai stage3-6@kampusone.invalid. Password hilang lagi setelah `supabase db reset`.

`powershell -File supabase/tests/auth_local.ps1` menguji adapter Auth Flutter terhadap stack lokal. Skrip membuat empat akun sementara dengan password acak (mahasiswa aktif, admin aktif, dosen nonaktif, user tanpa profil), menjalankan test/integration/supabase_auth_local_test.dart, lalu menghapus akun itu dan memeriksa bahwa tidak ada yang tersisa. User seed tidak disentuh. Pada `flutter test` biasa, tes integrasi ini dilewati.
