# KampusOne · aturan untuk semua coding agent

1. Sebelum bekerja, baca docs/PROJECT_PROGRESS.md dan docs/HANDOFF.md, lalu docs/DECISIONS.md dan temuan terkait di docs/PROJECT_AUDIT.md. Periksa git status -sb. Jaga perubahan milik pengguna.
2. Baca docs/PROJECT_INSTRUCTIONS.txt dan docs/STAGE_02_INSTRUCTIONS.txt sebagai acuan utama. Keduanya rekonstruksi. Pertahankan ERD konseptual dan verifikasi skema fisik sebelum migrasi. Jangan menetapkan aturan kampus dari seed demo. Jangan ubah config.json. Gunakan UI → Riverpod → antarmuka repository → implementasi mock atau Supabase. Stage 2 memakai simulasi.
3. Bagi pekerjaan menjadi unit kecil yang bisa diverifikasi. Sebelum mengubah apa pun, tulis tujuan, batas dan kriteria selesai unit di HANDOFF. Pertahankan desain KampusOne, requirement, ERD, arsitektur per fitur, repository, Riverpod, navigasi per peran dan ID/EN.
4. Setelah setiap unit segera perbarui PROJECT_PROGRESS dan HANDOFF. Catat file yang dimodifikasi, hasil perintah dan pengujian, error, hal belum diuji dan langkah berikutnya. Simpan checkpoint saat ada hambatan atau sebelum sesi terputus agar agen lain bisa meneruskan meski usage limit tercapai. Jangan menunggu akhir stage.
5. Catat perubahan terverifikasi di CHANGELOG dan keputusan beserta alasannya di DECISIONS. Bedakan simulasi, implementasi, pengujian dan penerimaan. Tombol, route dan build sukses saja tidak membuktikan alur berfungsi.
6. Jalankan flutter analyze, flutter test dan uji terarah sesuai dampak. Periksa build, ukuran layar, bahasa dan lintas peran bila relevan. Tinjau git diff dan git status sebelum menyerahkan.
7. Jangan mencatat kredensial atau secret key di kode, dokumen, log maupun Git. Jaga config.json tetap lokal. Jangan commit, push atau mengubah database remote tanpa persetujuan pengguna.
8. Ikuti ruang lingkup sesi. Periksa batas tahap dan operasi Git pada handoff terkini; ikuti persetujuan pengguna untuk checkpoint, perpindahan branch, dan tahap selanjutnya.
