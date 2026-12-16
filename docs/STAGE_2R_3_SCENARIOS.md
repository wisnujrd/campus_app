# Skenario penerimaan Stage 2R-3

Gunakan satu proses aplikasi demo tanpa reload untuk skenario lintas akun. Fixture memakai demo mahasiswa dan dosen yang memiliki enrollment/penugasan sama. Gunakan fixture kedua di tes untuk membuktikan isolasi. Tahap ini disiapkan sebagai rencana, menunggu persetujuan.

| Alur | Data dan aksi | Hasil yang diharapkan | Batas |
|---|---|---|---|
| KRS → keputusan | Mahasiswa dengan draf memilih penawaran legal, ajukan, admin tinjau | Status berubah sekali, item terkunci. Persetujuan menghasilkan enrollment tepat sekali | Bagian keputusan, revisi dan enrollment menunggu 2D |
| Presensi | Dosen IF501 buka sesi dan mahasiswa terdaftar mencoba luar serta dalam radius | Luar ditolak, dalam tercatat satu kali, token berputar dan rekap dosen berubah | Perangkat terpisah menunggu backend |
| Materi | Dosen buat draf, terbitkan dan mahasiswa tandai dipelajari | Draf privat, materi muncul dan progres akun berubah | File bersifat metadata |
| Tugas dan feedback | Dosen buat tugas, mahasiswa kirim, dosen nilai | Kiriman muncul di roster, feedback terlihat oleh pemilik, akun lain tidak melihat | Aturan waktu demo dan belum ada Storage |
| Publikasi nilai | Dosen isi komponen IF501 lengkap dan publikasikan | Kelas terkunci, KHS dan ringkasan mahasiswa berubah, notifikasi dikirim | Bobot dan batas kelulusan demo |
| UKT | Mahasiswa buat transaksi, simulasi gagal, ulang dan berhasil | Hanya sukses melunasi, status dashboard dan riwayat sesuai, bukti dapat dibuka ulang | Gateway mock |
| Surat | Mahasiswa ajukan, admin minta revisi, setujui, terbitkan | Riwayat konsisten, hanya surat terbit memiliki pratinjau, akses terbatas | Dokumen simulasi |
| Notifikasi | Ulangi event, buka inbox pada dua akun | Satu event per penerima, badge menurun saat dibaca, rujukan hilang mendapat pesan | Tidak ada pengiriman lintas perangkat |
| Navigasi | Uji 360, 390, 768, 1280, 1440 px, ID/EN, gelap/terang | Profil, dashboard dan kalender sesuai peran; logout mengosongkan akses | Tambahkan pemeriksaan Chrome dan perangkat fisik |
