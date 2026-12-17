# Kelengkapan fitur KampusOne setelah 2D

Status berlaku untuk workspace dan konfigurasi demo. Acuan mencakup PROJECT_INSTRUCTIONS, STAGE_02_INSTRUCTIONS, audit dan rekonstruksi ERD konseptual. Skema fisik belum tersedia. Bukti lintas perangkat dan produksi dicatat terpisah.

| Requirement | Status | Implementasi dan celah |
|---|---|---|
| Login, logout, guard per peran | Complete in Demo | Sesi dan route guard. Logout mengakhiri akses profil aktif. |
| Akun, perubahan password, biometrik | Pending Backend | Auth nyata dan pemulihan akun menunggu integrasi. Biometrik tidak tersedia dalam scope. |
| Profil mahasiswa dan dosen | Partial | Nama, avatar, email, NIM/NIDN, prodi, angkatan, semester dan kelas jika relevan. Nama prodi mengikuti master. Informasi fakultas belum ditampilkan. Status resmi serta foto unggahan belum memiliki sumber data. |
| Kartu mahasiswa digital | Not Applicable | Motif kartu di referensi visual belum ditetapkan sebagai requirement. Usulan membutuhkan persetujuan sebelum implementasi. |
| Bahasa ID/EN, tema light/dark/system, informasi aplikasi | Complete in Demo | Preferensi tampilan per proses, pilihan tema dan locale, info aplikasi, tautan pusat notifikasi. |
| Penyimpanan preferensi pada restart dan preferensi notifikasi akun | Not Implemented | Tidak ada penyimpanan preferensi aktif. Notifikasi in-app tetap tersedia. |
| Dashboard mahasiswa | Complete in Demo | Identitas, IPS dari semester terbaru yang memiliki nilai, IPK, SKS, jadwal, sesi aktif, status KRS, UKT, materi, tugas, pengumuman, notifikasi dan surat. |
| Dashboard dosen | Complete in Demo | Jadwal, kelas, peserta, sesi, kiriman, tugas belum dinilai, pengumuman dan badge notifikasi. |
| Kalender kuliah mahasiswa dan dosen | Complete in Demo | Harian/mingguan pada pekan referensi mock, detail dan tautan peran. Data mengikuti enrollment atau kelas yang diampu. |
| KRS daftar, aturan, status dan pengajuan | Complete in Demo | Validasi repository, kuota, SKS, bentrok, prasyarat, penguncian dan riwayat. |
| Keputusan KRS, revisi admin, pembuatan enrollment | Complete in Demo | UI admin, catatan, validasi ulang, enrollment idempotent dan kuota. Jadwal memakai semester aktif. |
| Nilai, IPS/IPK, KHS dan publikasi dosen | Complete in Demo | Isolasi, filter semester, publikasi, penguncian dan kalkulasi tetap memakai aturan demo. |
| Transkrip dan ekspor KHS | Not Applicable | Belum ditetapkan dalam acuan yang tersedia. |
| Presensi dan QR proyektor | Complete in Demo | Token 30 detik, geofence, dua mode, catatan dan rekap dalam satu proses. |
| Sinkronisasi presensi dan validasi server | Pending Backend | Supabase, waktu server dan penilaian risiko lokasi. |
| UKT dan histori | Complete in Demo | VA dan QRIS simulasi, idempotensi, status, bukti dan rekonsiliasi ringkasan. |
| UKT sandbox dan transaksi resmi | Pending Backend | Gateway server dan webhook. |
| E-Learning dan feedback | Partial | Materi, progres, tugas, revisi, pengumuman dan skor. Catatan pribadi serta alur file permanen belum tersedia. |
| Surat Digital | Complete in Demo | Pengajuan, review, revisi, approval, penolakan, penerbitan, pratinjau. PDF tidak ditetapkan sebagai keluaran tahap ini. |
| Surat resmi dan Storage | Pending Backend | Nomor institusi, penyimpanan privat, verifikasi dan tanda tangan. |
| Notification Center dan event in-app | Complete in Demo | Penerima, kategori, status baca, tautan dan pengingat ketika halaman dibuka. |
| Notifikasi keputusan KRS dan pengajuan admin | Complete in Demo | Event pengajuan KRS dan surat masuk ke admin. Keputusan KRS dan surat dikirim ke pemilik. |
| Realtime, push dan penjadwalan notifikasi | Pending Backend | Tidak berjalan lintas sesi perangkat atau di latar belakang. |
| Assessment mandiri, diskusi/forum, skripsi, portofolio dan AI | Not Implemented | Placeholder disajikan sebagai menu yang sedang dikembangkan. Tidak menambah workflow di luar scope. |

| Tambahan 2D | Status | Implementasi dan batas |
|---|---|---|
| Dashboard, admin routes dan audit trail | Complete in Demo | Statistik store, notifikasi admin, tautan modul, audit dalam memori. |
| Administrasi mahasiswa dan dosen | Complete in Demo | Pencarian, filter, pembuatan, edit dan penonaktifan. Mekanisme login memakai kredensial demo yang sudah ada. |
| Fakultas, prodi, tahun, semester, ruang, kurikulum, mata kuliah dan kelas | Complete in Demo | CRUD dan validasi relasi, tautan kurikulum ke mata kuliah, kelas dan prasyarat, penugasan serta jadwal. |
| Kebijakan kurikulum dan status akademik formal | Pending Backend | Master demo dan status akses cukup untuk simulasi. Kebijakan universitas dan ERD fisik perlu dikonfirmasi. |
| Monitoring administrasi | Complete in Demo | Tagihan dan transaksi, surat, peserta, riwayat presensi, ringkasan publikasi nilai, aktivitas dan pengumuman bertarget. |

## Stage 2E dan Stage 3

| Area | Kondisi |
| --- | --- |
| Fitur mahasiswa, dosen dan admin | Mode simulasi, regresi 58 tes lulus |
| Database foundation | Terverifikasi parsial, tujuh migrasi dan seed lulus pada PostgreSQL PGlite |
| Backend Auth/Storage/Realtime dan integrasi repository | Kontrak tersedia. Integrasi Stage 4 menunggu persetujuan |
| Runtime platform | Build demo Web/APK berhasil. Uji browser/perangkat pada sesi ini masih pending |

## Stage 3 · Status terbaru

| Area | Kondisi |
| --- | --- |
| Database foundation | Terverifikasi pada Supabase lokal native. Migrasi, seed, Auth, izin HTTP, transaksi, concurrency, Storage dan signed URL lulus. |
| Layanan Realtime | Sehat, publikasi domain dan subscription masuk Stage 4. |
| Mode demo | Regresi 58 tes, analyze Web dan APK debug lulus. |
| Kebijakan resmi | Konfirmasi diperlukan sesuai DECISIONS.md. |

## Stage 4A dan 4B

| Area | Keadaan |
| --- | --- |
| Auth, profil, peran, akun | Supabase lokal dan Edge. Lulus HTTP serta Flutter VM. |
| Akademik | Master, KRS, enrollment, roster, jadwal, nilai dan dashboard tersambung ke backend lokal. |
| Demo | Seluruh modul existing tetap dapat digunakan dalam mode demo. |
| Integrasi modul lanjutan | Rute backend menampilkan status tertunda. Data mock hanya pada demo. |
| Lingkungan remote dan perangkat fisik | Menunggu persetujuan atau verifikasi manual. |


## Baseline setelah merge

4A/4B memakai adapter backend yang sama untuk akademik dan satu kontrak Auth hasil penggabungan. Demo tetap tersedia. Modul 4C-4F belum diintegrasikan dalam unit merge.


## Integrasi PR #3-#6

Notifikasi: backend list, unread, mark one/all, filter dan navigasi. Realtime dan badge backend lintas layar belum tersedia. Surat: backend draft, revisi, review, reject, approve, issue dan preview simulasi. Lampiran aktual serta PDF/download resmi belum tersedia. UKT: tagihan, status dan riwayat mahasiswa baca saja. Server checkout, monitoring UKT admin, gateway sandbox, bukti resmi dan webhook aplikasi masih tertunda.

## Stage 4C
| Area | Status |
| --- | --- |
| Sesi, QR server, geofence, daftar hadir dan riwayat | Terverifikasi lewat native HTTP dan test Flutter terarah. |
| Realtime kelas | Terverifikasi via klien WebSocket terpisah, termasuk isolasi peran dan reconnect. |
| Kamera, GPS dan proyektor lintas laptop/HP | Implementasi tersedia; penerimaan fisik menunggu. |
| Modul tim | Notifikasi, surat digital, UKT, Auth dan akademik tetap tersedia sesuai baseline. |

## Stage 4C-R
| Area | Kondisi |
| --- | --- |
| Planning kelas dan pertemuan | Workflow admin, preview, agenda dan perubahan tanggal satu pertemuan tersedia. |
| Penugasan | Pengajuan, respons dosen, review admin, event persisten dan notifikasi. |
| KRS, jadwal dan presensi | Menggunakan penugasan diterima dan pertemuan yang sudah tersimpan. Pembukaan ulang mempertahankan catatan per pertemuan. |
| Arsip legacy | ID dan histori tetap ada. Tanggal yang tidak diketahui tetap kosong. |
| E-Learning | Referensi pertemuan materi menjadi opsional, FK kelas tetap berlaku. Pekerjaan fitur menunggu Stage 4D. |
| Uji fisik | Menunggu perangkat. |

## Stage 4C-R Completion
Wizard dan direktori kelas tersedia pada mode lokal Supabase. Demo mempertahankan alurnya yang sudah ada. Penerimaan UX oleh pengguna dan pengujian kamera/GPS fisik masih tertunda.

## Stage 4D
Backend lokal: kelas, materi umum/pertemuan, progres, tugas/draft, revisi, penilaian/feedback, pengumuman, notifikasi dan lampiran nyata. Demo memakai jalur lama. Uji Android fisik dan penerimaan pengguna tertunda.
