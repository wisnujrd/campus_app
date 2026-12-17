# Pengembangan dan verifikasi Supabase lokal

Aktifkan Docker Desktop dengan Linux containers dan backend WSL 2 pada Windows. Untuk lingkungan lain, gunakan Docker Engine yang mendukung Supabase CLI. Jalankan dari root repo. Gunakan Node.js dan dependency CLI dari lockfile.

```powershell
npm.cmd ci
$env:DO_NOT_TRACK = '1'
npx.cmd --no-install supabase --version
docker context show
docker info --format '{{.OSType}} {{.ServerVersion}}'
npx.cmd --no-install supabase start
npx.cmd --no-install supabase status
```

Status CLI berisi kredensial lokal. Simpan di sesi lokal dan hindari menyalinnya ke log bersama. Startup pertama mengunduh image. Jika perintah Docker belum ditemukan, tambahkan direktori bin dari instalasi Docker Desktop ke PATH proses. Pada instalasi per pengguna, direktori dapat berada di `%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin`. Untuk konflik port, cek proses yang mendengarkan pada 54321–54324 dan layanan stack lain. Untuk layanan tidak sehat, gunakan `docker ps` dan log container terkait. Jangan menghapus volume atau image secara massal.

## Reset dan pengujian

Verifikasi container `supabase_db_kampusone-local`, koneksi loopback dan isi database terlebih dahulu. Perintah reset berikut hanya untuk stack lokal yang dapat dibuang. CLI 3.6.0 menggunakan proyek lokal dari workspace sebagai target default. Jangan memakai opsi `--remote`, menghubungkan CLI ke proyek remote, atau menjalankan `db push`.

```powershell
npx.cmd --no-install supabase db reset
$testModules = Join-Path $env:TEMP 'kampusone-native-test'
npm.cmd install --prefix $testModules --no-save --package-lock=false pg@8.16.3
node supabase/tests/run_native.cjs (Join-Path $testModules 'node_modules/pg')
```

Reset menerapkan migrasi terurut dan seed otomatis. Runner menjalankan `native_smoke.sql`, suite business logic native dengan rollback, HTTP Auth/RLS/Storage, dan kompetisi transaksi dengan dua koneksi yang teramati menunggu lock. Fixture HTTP mengaktifkan password acak sementara pada lima akun seed dan membuat akun lokal tanpa profil untuk uji negatif. Password dibuat di memori saat pengujian. Setelah selesai, reset ulang stack fixture untuk membersihkan perubahan Auth, notifikasi, persetujuan KRS, presensi, dan transaksi sintetis. Skrip HTTP menghapus dokumen uji melalui Storage API. Jika pengujian terputus, periksa objek uji yang tertinggal sebelum pengulangan.

```powershell
npx.cmd --no-install supabase stop --project-id kampusone-local
# Untuk memulai kembali dari workspace yang sama
npx.cmd --no-install supabase start
```

Untuk ruang lingkup RLS, transaksi, dan kontrak backend lihat [Database Foundation](DATABASE_FOUNDATION.md). Pengiriman event Realtime KampusOne, verifikasi signature QR, otorisasi endpoint penandatangan Storage, dan adapter Flutter dirancang pada [mapping Stage 4](../architecture/SUPABASE_STAGE4_MAPPING.md). [Supabase local development](https://supabase.com/docs/guides/local-development/local-and-hosted-projects) · [Realtime Postgres Changes](https://supabase.com/docs/guides/realtime/postgres-changes)

## Integrasi Flutter dan Edge Function

Panduan konfigurasi lokal, Edge Function, tes Stage 4 dan status per modul ada di [integrasi lokal](../architecture/STAGE4_LOCAL_INTEGRATION.md). Runner fondasi tetap tersedia untuk regresi Stage 3.

## Regresi setelah merge

Runner Node adalah jalur utama. Supabase native SQL dan HTTP PowerShell tersedia sebagai pembanding. Jalankan runner yang memodifikasi seed hanya pada stack fixture disposable. Runner Node menguji JWT invalid, penolakan schema privat, signed URL yang dimodifikasi dan contention commit/rollback dengan observasi lock. Skrip PowerShell Auth menguji akun sementara dan membersihkannya.


## Integrasi PR #3-#6

Jalankan notifikasi, surat dan UKT melalui supabase/tests/{notifications,letters,payments}_local.ps1. Jalankan Edge campus-accounts untuk runner akademik. Skrip memakai akun sementara dan pembersihan terarah.

## Regresi Stage 4C
Runner native existing juga menjalankan attendance_local.cjs melalui native_http.cjs. Gunakan fixture disposable dan Node yang menyediakan WebSocket global. Runner menguji dua koneksi tulis paralel serta sesi GoTrue terpisah dengan publikasi presensi. Akun seed memakai password sementara selama suite. Untuk uji fisik, ikuti [panduan lokal Stage 4C](../architecture/STAGE4C_ATTENDANCE_LOCAL.md).
