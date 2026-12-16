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
