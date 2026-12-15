# Keputusan dan batas aturan · 15 Desember 2026

Catatan ini memisahkan arahan pengguna, perilaku kode saat audit dan hal yang perlu diputuskan. Tanggal keputusan historis tidak diketahui.

## Arahan pengguna
Pertahankan desain KampusOne, requirement, ERD dan arsitektur. Audit dahulu agar tahap Admin tidak dibangun di atas asumsi yang belum dikonfirmasi. Perubahan aplikasi, Stage 2D, commit, push dan perubahan database remote memerlukan persetujuan sesuai ruang lingkup pengguna.

## Kontrak yang diamati di a8f4a2b
- Pertahankan pembagian core, shared dan features. Halaman menggunakan provider Riverpod dan antarmuka repository. Gunakan batas ini agar penggantian sumber data dapat diuji terpisah dari tampilan.
- go_router membangun route dari navItems. Akses menu dan implementasi halaman perlu ditinjau bersama. Pemeriksaan peran di klien hanya mengatur UI.
- Satu MockDatabase per ProviderScope mempertahankan hasil publikasi saat logout dan login ulang dalam proses yang sama. Restart mengembalikan seed. Jangan menyamakan ini dengan persistensi.
- Demo hanya aktif dengan DEMO_MODE=true di luar release. Untuk uji lokal tanpa backend gunakan flutter run -d chrome --dart-define=DEMO_MODE=true tanpa config remote.
- Gunakan token, widget bersama dan ARB ID/EN. Ubah katalog sumber saat pengembangan terotorisasi dan hasilkan ulang lokalisasi lewat flutter gen-l10n.
- Waktu seed 14 Desember 2026, semester aktif sm-5 dan penawaran sm-6. KRS dapat diubah ketika draft atau revision_required. Pengajuan menghasilkan submitted. UI memeriksa kuota, prasyarat, bentrok dan batas demo 9 SKS.
- IF501 memakai bobot awal 30/30/40. Target bobot positif berjumlah 100 dan skor 0–100. Publikasi membutuhkan seluruh komponen peserta. FinalGrade mengunci kelas. IPK memakai rata-rata berbobot SKS. Skala demo hanya A, A- dan B.

## Keputusan yang masih terbuka
Instruksi proyek bagian 4 menetapkan admin sebagai pemberi keputusan KRS. Lima status adalah draft, submitted, revision_required, approved dan rejected. Persetujuan menghasilkan enrollment. Mahasiswa hanya mengakses data sendiri dan kelas yang diikuti. Dosen hanya mengelola kelas sendiri. Nilai hanya terlihat setelah terbit. Akun dibuat admin tanpa registrasi publik. QR demo berganti tiap 30 detik dengan validasi sesi, waktu, radius, enrollment dan duplikasi. Pembayaran Stage 2 hanya simulasi. Auth nyata, akun lewat backend aman dan RLS diperlukan sebelum penggunaan nyata.

Masih terbuka kebijakan skala nilai, kelulusan, pengulangan, batas SKS, reservasi kuota, pembatalan publikasi dan skema fisik.

## Stage 2R-1 · 15 Desember 2026
- Pengguna menyetujui 2R-1 saja. 2R-2 dan 2R-3 mendahului 2D yang ditunda.
- Profil sesi menentukan mahasiswa dan dosen. KRS dicari dengan pasangan mahasiswa dan semester. ID item mencakup ID KRS dan kelas. Pilihan divalidasi saat tambah dan diperiksa ulang saat submit sebelum status berubah.
- Ambang lulus demo sementara adalah 60 dari 100 (FinalGrade.demoPassScore). Nilai lebih rendah mendapat E/0, tetap masuk penyebut IPK dan tidak menambah SKS lulus atau memenuhi prasyarat. Nilai lulus tetap memakai skala demo lama. Konfirmasi ambang, pengulangan dan skala sebelum produksi.
- Enrollment menjadi sumber roster dan jumlah peserta kelas aktif. reservedSeats mewakili kursi simulasi penawaran semester depan yang belum memiliki roster. Draft atau submitted tidak membuat enrollment.
- Penugasan dosen diperiksa ulang untuk setiap mutasi. Komponen dan enrollment harus berasal dari kelas yang sama. Bobot diganti satu set lengkap agar kegagalan tidak menyisakan sebagian perubahan.
- Profil tambahan adalah fixture mock untuk tes dan tidak memperluas daftar akun login demo. Otorisasi ini terbatas pada aplikasi simulasi.

## Kontribusi dan tampilan setelah 2R-1
Pengguna menyetujui integrasi selektif dan perubahan visual sebelum 2R-2. Sumber fungsi tetap workspace. ZIP hanya memasok pola pencarian kelas, kalender, tautan dan presentasi. Lihat CONTRIBUTION_AUDIT untuk konflik SQL serta versi. E-Learning hanya menampilkan enrollment dan metadata materi yang tersedia. Pencarian tidak menciptakan materi, progres, tugas atau hak akses.

Gunakan panduan visual lampiran dan docs/design-system.md di ZIP sebagai acuan sementara karena screenshot belum tersedia. Komponen AppCard, BlueBanner, HeaderStack, ServiceIcon dan CardGrid menyatukan pola visual. Ponsel memakai tujuan utama tiap peran, tablet sidebar ikon mulai 600 px dan desktop sidebar dengan label mulai 1024 px. KRS dan nilai mahasiswa tersedia langsung di sidebar. Tujuan yang belum siap dikelompokkan di Profil > Lainnya dan tetap memiliki placeholder. Otorisasi tidak berubah.

## Acuan visual download.png
Gambar yang dilampirkan pengguna menggantikan acuan sementara unit 3 untuk tampilan mobile. Gunakan header terintegrasi, identitas akun aktif, ringkasan bertumpuk, kartu nilai berbaris dan pilihan tanggal pada header. Pertahankan sidebar dan grid untuk layar lebar. Tren nilai tetap dapat dibuka melalui ikon grafik. Ikuti layanan yang tersedia pada setiap peran. Contoh foto, label status, angka, progres, SSO, QR, pembayaran, dan tanda tangan pada gambar tidak memberi izin menambah data atau alur bisnis.
