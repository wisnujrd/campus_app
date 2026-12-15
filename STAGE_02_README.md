# Stage 2A: login demo, navigasi per peran, data tiruan bersama

## File baru
- lib/shared/models/entities.dart
- lib/shared/mock/mock_database.dart
- lib/shared/providers/mock_database_provider.dart
- lib/features/auth/repositories/auth_repository.dart
- STAGE_02_README.md

## File yang ditimpa
- lib/features/auth/pages/login_page.dart
- lib/shared/providers/app_providers.dart
- lib/features/dashboard/repositories/dashboard_repository.dart
- lib/features/dashboard/providers/dashboard_provider.dart
- lib/features/profile/pages/profile_page.dart
- lib/l10n/app_id.arb, lib/l10n/app_en.arb
- test/widget_test.dart

Tidak ada dependency baru.

## Akun demo (kata sandi: demo123)
| Peran | Email |
|---|---|
| Mahasiswa | budi.santoso@kampus.ac.id |
| Dosen | andi.wijaya@kampus.ac.id |
| Admin | admin@kampus.ac.id |

## Menjalankan (mode demo hanya aktif di build non-release)
    flutter pub get
    flutter gen-l10n
    flutter analyze
    flutter test
    flutter run -d chrome --dart-define-from-file=config.json --dart-define=DEMO_MODE=true

## Berfungsi (simulasi)
Login dan validasi, logout, route guard per peran, identitas di Profil,
Beranda mahasiswa dari data bersama. Data hanya di memori dan reset saat restart.
Waktu demo dikunci di Senin, 14 Desember 2026 08:30.

## Belum tersedia
Lupa/reset kata sandi, autentikasi Supabase, fitur mahasiswa lain (2B),
dosen (2C), admin (2D), integrasi dan pengujian akhir (2E).

## Catatan
- Skala nilai demo: A >= 85 (4.0), A- >= 80 (3.7). Bukan aturan kampus.
- Mata kuliah semester 1-3 memakai nama pengganti ("Mata Kuliah 1" dst).
- Judul materi di Beranda masih ditulis tetap; tabel materi dibuat di 2B.
- Belum dijalankan dengan Flutter SDK (tidak tersedia saat penyusunan).
