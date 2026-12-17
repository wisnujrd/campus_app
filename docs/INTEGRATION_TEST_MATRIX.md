# Matriks pengujian integrasi 2R-3 dan 2D

| ID | Modul dan role | Skenario dan hasil yang diharapkan | Hasil aktual | Jenis | Status | Batas |
|---|---|---|---|---|---|---|
| R3-01 | Sesi mahasiswa/dosen/admin | Login, logout, pergantian akun dan guard memisahkan identitas | Tes sesi dan navigasi profil/inbox tersedia | Widget dan provider | Passed | Auth mock |
| R3-02 | KRS mahasiswa | Validasi, submit, penguncian dan notifikasi | suite KRS dan shared store | Repository dan lintas modul | Passed | Keputusan admin di D-01 |
| R3-03 | KRS admin | Keputusan mengubah enrollment, jadwal, kuota dan notifikasi | Sebelum 2D UI belum tersedia | UI | Pending Admin | Workflow demo |
| R3-04 | Presensi dosen/mahasiswa | Buka, rotasi QR, proyektor, lokasi, akses, submit dan rekap | attendance dan attendance_flow | Widget dan repository | Passed | Dalam satu proses |
| R3-05 | E-Learning dosen/mahasiswa | Publikasi, progres, tugas, revisi, feedback, isolasi | learning dan contribution | Widget dan repository | Passed | Metadata file |
| R3-06 | UKT mahasiswa | Status, idempotensi, ringkasan, bukti, notifikasi | payment dan payment_receipt, integrasi event | Widget dan repository | Passed | Gateway simulasi |
| R3-07 | Nilai dosen/mahasiswa | Bobot, publikasi, agregat, penguncian, isolasi | stage_02c dan remediation_lecturer | Repository lintas role | Passed | Skala demo |
| R3-08 | Surat mahasiswa/admin | Pengajuan, revisi, terbit, pratinjau dan notifikasi | campus_services | Widget dan repository | Passed | Dokumen simulasi |
| R3-09 | Notifikasi semua peran | Privasi, status baca, rujukan hilang, akses di semua ukuran | campus_services, cross_role_integration dan responsive_navigation | Widget dan repository | Passed | Satu proses |
| R3-10 | Browser dan perangkat | Pencocokan UI langsung, file dan kamera nyata | Belum diverifikasi pada tahap ini | Runtime | Blocked | Runner Chrome sebelumnya mengalami CanvasKit 404 |
| R3-11 | Sinkronisasi perangkat | Presensi, Realtime, Storage, pembayaran, dan autentikasi server | Infrastruktur remote di luar tahap simulasi | Runtime | Pending Backend | Supabase dan gateway |

## Stage 2D

| ID | Modul dan role | Skenario dan hasil yang diharapkan | Hasil aktual | Jenis | Status | Batas |
|---|---|---|---|---|---|---|
| D-01 | KRS admin dan mahasiswa | UI approval menciptakan satu enrollment, memperbarui kuota dan jadwal aktif, keputusan ulang ditolak | Widget admin_stage mengamati store, notifikasi dan jadwal mahasiswa setelah semester diaktifkan | Widget dan repository | Passed | Penawaran demo tetap term KRS yang sudah ditetapkan |
| D-02 | Keputusan KRS | Revisi/penolakan wajib alasan dan tidak menambah enrollment | Catatan dan status terlihat dari repository mahasiswa | Repository lintas role | Passed | Tidak ada persetujuan otomatis |
| D-03 | Identitas | Tambah dua jenis akun, tolak duplikat, nonaktifkan tanpa hapus | Akun demo baru autentikasi dan akun nonaktif ditolak | Repository lintas role | Passed | Auth mock dan kredensial demo bersama |
| D-04 | Master | Relasi prodi, kurikulum, jadwal, penugasan, larangan hapus entitas yang dipakai | admin_stage memeriksa induk, bentrok, penugasan, relasi kurikulum dan penghapusan | Repository | Passed | Tidak memberlakukan kurikulum baru otomatis |
| D-05 | UKT | Admin mengatur tagihan, mahasiswa checkout, perubahan nominal ditolak | Nominal transaksi sesuai tagihan, status pending dipertahankan | Repository lintas role | Passed | Gateway demo |
| D-06 | Surat | Notifikasi pengajuan ke admin, verifikasi dan terbit melalui workflow existing | campus_services | Widget dan repository | Passed | Pratinjau simulasi |
| D-07 | Navigasi dan pengumuman | Guard URL admin, sidebar/canvas responsif, pengumuman hanya ke role target | admin_stage dan responsive_navigation | Widget dan repository | Passed | Tidak ada push |
| D-08 | Persistensi dan otorisasi server | Akun, audit, notifikasi, KRS, UKT dan Storage lintas perangkat | Belum tersedia | Runtime | Pending Backend | Tahap Supabase |

## Verifikasi Stage 2E

| Cakupan | Bukti | Status |
|---|---|---|
| Login, role guard, pergantian akun, UI responsif | Suite sesi dan responsive_navigation | Passed |
| KRS, approval, enrollment, roster, jadwal dan kuota | stage_02b, admin_stage dan cross_role_integration | Passed |
| Presensi, QR proyektor, validasi dan monitoring | attendance, attendance_flow dan cross_role_integration | Passed |
| E-Learning, nilai, feedback, notifikasi | learning, stage_02c, remediation_lecturer, contribution dan cross_role_integration | Passed |
| UKT, bukti dan PageStorage | payment, payment_receipt dan cross_role_integration | Passed |
| Surat dan notifikasi privat | campus_services | Passed |
| Runtime Chrome headless | Runner baru kembali mengembalikan HTTP 404 pada CanvasKit JS dan WASM | Blocked |
| Kamera, GPS, pemilih file, browser interaktif | Checklist manual | Pending Manual Verification |
| Sinkronisasi antarperangkat, Storage, Auth nyata dan payment gateway | Belum terhubung pada Flutter demo | Pending Backend |

## Stage 3 · SQL

| Integrasi | Hasil |
| --- | --- |
| Empty DB → migrasi → seed → tes | Lulus di PGlite |
| JWT claim stub → scope role → policy dan grant | Lulus untuk anon, mahasiswa, dosen, admin dan akun nonaktif |
| KRS → enrollment, presensi → rekap, pembayaran → tagihan | Lulus pada SQL lokal |
| Nilai → publikasi, tugas → revisi, surat → histori | Lulus pada SQL lokal |
| Storage SQL dan pembatasan direct access | Lulus dengan stub |
| Contention dua koneksi, Auth/PostgREST/Storage HTTP | Pending native. Lihat runbook Database Foundation |

## Stage 3 Final Verification · Hasil native · 16 Desember 2026

| Area | Status | Bukti |
| --- | --- | --- |
| Startup, reset lokal, migrasi, seed | Passed | CLI 3.6.0, Docker Linux 29.10.2, PostgreSQL 17.12. Katalog berisi 7 migrasi, 42 tabel ber-RLS, 41 policy, 24 fungsi, 5 trigger dan 6 bucket privat. |
| GoTrue Auth | Passed | Lima login seed, role dan profil, token, logout dan refresh revocation, akun tanpa profil dan nonaktif. |
| PostgREST dan RLS | Passed | Anon ditolak, isolasi antarmahasiswa dan antardosen, akses admin, penolakan eskalasi metadata dan modifikasi langsung, RPC inbox dan surat. |
| Constraint dan transaksi | Passed | Smoke SQL dan suite native rollback untuk KRS, presensi, UKT, nilai, E-Learning, surat dan inbox. Regresi PGlite juga lulus. |
| Kontensi dua koneksi | Passed | Lock terlihat pada koneksi kedua. Satu seat dan riwayat KRS, satu presensi, satu event settlement yang idempotent. |
| Storage | Passed | Enam bucket melalui HTTP, baca/tulis tepercaya, akses pengguna langsung ditolak, ukuran/MIME, kepemilikan metadata, upload/update/delete, signed URL dan expiry. |
| Realtime | Passed untuk startup, Pending Stage 4 untuk domain | Service healthy. Tidak ada tabel KampusOne dalam publication. Isolasi event, reconnect dan deduplikasi domain menunggu integrasi. |
| Adapter dan layanan backend | Pending Stage 4 | QR signature, otorisasi penandatangan Storage, endpoint mutasi interaktif dan integrasi Flutter. |
| Kebijakan kampus | Pending Business Rule Confirmation | Lihat matriks di DECISIONS.md. |
| Flutter | Passed untuk regresi demo | pub get, gen-l10n, analyze, 58 tes, Web dan APK debug DEMO_MODE=true, git diff --check. |
| Perangkat fisik | Pending Manual Verification | GPS dan kamera sintetis pada tes. |

Uji Chrome terarah terhadap checkout dan bukti pembayaran kembali tertahan pada loading. Pemeriksaan server runner mengembalikan HTTP 404 untuk canvaskit/chromium/canvaskit.js dan canvaskit.wasm. Runner dihentikan setelah diagnosis. Status uji browser terpisah dari suite Flutter VM dan build Web.

## Stage 4A dan 4B · Matriks lokal

| Skenario | Hasil |
| --- | --- |
| Auth, role dan sesi | HTTP GoTrue dan Flutter VM lulus untuk mahasiswa, dosen dan admin, pemulihan sesi SDK aktif, isolasi akun, login salah dan logout. |
| Provisioning | Edge melalui HTTP lulus, termasuk anonim/dosen/mahasiswa ditolak, tanpa profil, duplikasi email/identitas, payload role/mass assignment ditolak, retry partial, edit, dan status nonaktif. |
| Aturan akademik | Admin dapat mengubah kebijakan semester dan skala, mahasiswa ditolak, input invalid ditolak. |
| Master kelas dan jadwal | Fixture dibuat dan diperbarui dari HTTP. Penghapusan kelas kosong lulus, kelas yang memiliki histori tetap tertahan. |
| KRS hingga roster | Penawaran sebelum draft, add/remove/submit, keputusan admin, kuota, notifikasi, enrollment dan roster dosen lulus. |
| Nilai dan persisten | Input dan publikasi via HTTP, akses dosen, mahasiswa/admin ditolak, skor invalid ditolak, rekap Flutter dibaca melalui sesi independen, nilai terkunci dan notifikasi tersimpan. |
| Regresi database | PGlite dan runner Stage 3 native lulus. Klik perangkat fisik belum diuji. |
| Mode lanjutan | QR/presensi, learning, pembayaran, surat, notifikasi UI, Storage aplikasi dan Realtime menunggu substage berikutnya. |

Build Web demo, APK demo, Web Supabase lokal, APK Supabase lokal, analyze dan git diff check lulus. Flutter 59 lulus reguler dan 2 lulus dengan runner native. Smoke Chrome headless dengan CanvasKit dibundel lulus untuk login terpulihkan dari fixture, role guard dan jaringan. Browser klik manual dan Android masih menunggu verifikasi. Tidak ada perangkat aktif pada ADB.


## Regresi merge

PGlite, native SQL, RLS/Storage HTTP dan contention KRS setelah commit/rollback, presensi serta pembayaran lulus. Smoke native SQL PowerShell tim juga lulus dalam transaksi rollback.


Flutter analyze bersih, 86 tes reguler lulus dengan 7 opt-in dikecualikan. Dua tes race tambahan lulus pada suite Auth terarah 14/14. Enam tes Auth opt-in dan runner Stage 4A/4B termasuk Chrome lulus. Uji browser memakai sesi fixture GoTrue untuk reload, guard dan putus/pulih koneksi.


Build akhir lulus untuk Web dan Android debug pada kedua mode. APK backend memakai endpoint loopback untuk ADB Reverse. Runtime Android fisik masih pending.


## Integrasi PR #3-#6

Gabungan: Flutter analyze bersih, 148 tes reguler lulus, 16 opt-in. Supabase lokal: notifications 2/2, letters 3/3, UKT 4/4, Stage 4A/4B HTTP dan Flutter VM lulus. Surat menguji transisi dan notifikasi, UKT menguji isolasi dan penolakan tulis.

Native Foundation lengkap lulus pada migrasi ke-15, termasuk seed, RLS, Storage signed URL dan contention KRS commit/rollback, presensi serta pembayaran. Chrome headless lulus untuk API notifikasi, surat, UKT, reload sesi, guard dan putus/pulih koneksi. Auth lokal 6/6, notifikasi 2/2, surat 3/3, UKT 4/4 dan satu tes VM native 4A/4B.

Empat build debug lulus. Pemindaian kredensial Web dan APK lulus. ADB tidak melihat perangkat aktif, sehingga runtime Android fisik belum diuji.

## Stage 4C
| Skenario | Hasil |
| --- | --- |
| Fresh fixture dan upgrade lokal | Migrasi 16/16 lulus pada PostgreSQL 17 lokal. |
| Auth, RLS, Storage dan transaksi existing | Runner native lulus. |
| Sesi, QR, GPS dan request paralel | Native HTTP lulus untuk otorisasi, rotasi, token invalid/kedaluwarsa, batas radius, posisi tua, akurasi, status nonaktif/ditutup, dan duplikasi. |
| Realtime dan history | Klien terpisah menerima event sesuai enrollment/pengampu, history scoped dan reconnect lulus. |
| Proyeksi, kamera serta GPS Xiaomi | Penerimaan fisik menunggu. |

Regresi akhir: Flutter 151/151 reguler, 16/16 opt-in via runner lokal, analyzer bersih. Chrome headless membuktikan pemuatan presensi dan rute tim dari Supabase lokal, reload sesi, otorisasi dan pemulihan jaringan. Empat build debug dan pemeriksaan nilai privileged pada paket lulus. Kamera dan GPS fisik belum diuji.

## Stage 4C-R
| Skenario | Hasil |
| --- | --- |
| Upgrade dan instalasi baru | Stack utama upgrade 16 ke 20 migrasi. Fixture terpisah pada 46221/46222 lulus instalasi baru serta regresi native. |
| PostgreSQL, Auth, RLS, Storage | 46 tabel ber-RLS, 44 policies, 56 fungsi, 8 trigger, 6 bucket privat, 2 tabel publikasi. Native SQL, HTTP dan contention lulus. |
| Presensi | Pertemuan tanpa jadwal atau di masa depan ditolak. Histori terkunci, reopen memakai sesi baru, QR lama ditolak dan rekap tetap ada. Realtime dan reconnect lulus. |
| Penugasan dan KRS | Stage4 runner memverifikasi tanggal, agenda, penolakan, konfirmasi ulang, histori dan gate KRS. |
| Flutter | 153 tes reguler dan 16 opt-in lulus. |
| Fisik | Belum dijalankan. |

Chrome headless lulus untuk mahasiswa, dosen dan admin, termasuk API presensi atau pengajuan sesuai peran. Regresi konflik dosen dan persaingan pengajuan lulus. Empat build debug lulus, scan artefak menolak nilai privileged; paket lokal hanya memakai konfigurasi publik. ADB belum menemukan perangkat terotorisasi.

## Stage 4C-R Completion
Upgrade lokal dan fresh fixture lulus pada 22 migrasi, 46 tabel ber-RLS, 44 policies, 57 fungsi, 8 trigger, 6 bucket privat dan 2 tabel publikasi. Native SQL/HTTP/Storage/Realtime serta contention lulus. Uji Stage 4 mencakup override tanggal saat create, kandidat konflik admin-only, proposal paralel, penolakan, konfirmasi ulang dan KRS. Flutter 154 reguler dan 16 opt-in lulus termasuk tes widget wizard pada viewport 390 x 844.

Chrome headless smoke mahasiswa, dosen dan admin berhasil dengan akun independen; wizard admin dibuka melalui klik pada build lokal final. Screenshot 1366 x 900 dan 390 x 844 diperiksa. Setelah memakai navigator root, shell aplikasi tidak muncul pada wizard. Ini verifikasi Web, bukan uji HP fisik.

## Stage 4D
Upgrade stack utama serta instalasi fresh pada fixture Docker terpisah lulus. Katalog native: 24 migrasi, 46 tabel ber-RLS, 44 policies, 68 fungsi, 8 trigger, 6 bucket privat, 2 tabel publikasi domain. Native SQL/HTTP/Auth/Realtime/Storage dan contention modul existing lulus. Runner Stage 4 menguji kelas/peran, RLS, draft/publikasi, penolakan MIME/ukuran, upload/download, progres, revisi, penilaian, deadline, dan notifikasi. Adapter Dart terpisah lulus untuk upload file, rilis draft, unduh signed URL dan progres persisten.
