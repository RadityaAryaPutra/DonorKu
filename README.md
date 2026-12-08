# DonorKu

Aplikasi seluler Flutter untuk menghubungkan orang yang membutuhkan darah dengan pendonor yang tepat berdasarkan golongan darah, lokasi, dan kelayakan donor.

Proyek akhir mata kuliah Pemrograman Aplikasi Bergerak.
Penulis: Muhammad Raditya Arya Putra (NIM 24051214206).

## Masalah

Permintaan darah darurat umumnya disebar lewat grup chat dan media sosial, sehingga sulit menemukan pendonor yang cocok, dekat, dan layak, serta rawan informasi yang tidak terverifikasi.

## Peran

Pendonor, pemohon, dan admin (verifikator).

## Fitur

- Pendaftaran dan login dengan token (Laravel Sanctum).
- Pemohon membuat permintaan darah dan memilih lokasi rumah sakit di peta.
- Admin memverifikasi atau menolak permintaan sebelum tampil ke pendonor.
- Pencocokan pendonor berdasarkan golongan darah (ABO dan rhesus), jarak, dan jeda donor 90 hari.
- Pendonor menyatakan bersedia, pemohon menyetujui dan menandai donor selesai.
- Riwayat donor dan pembatalan tanggapan.
- Notifikasi dalam aplikasi dan kedaluwarsa otomatis permintaan.
- Peta lokasi rumah sakit (OpenStreetMap) dan tombol rute.
- Dasbor statistik untuk admin.

## Struktur folder

- `backend/` API Laravel 13 (PHP 8.3) dengan MySQL
- `frontend/` aplikasi Flutter
- `docs/` dokumen pendukung, termasuk script database `docs/donorku.sql`

## Menjalankan backend

Prasyarat: PHP 8.3, Composer, dan MySQL 8 (misalnya lewat Laragon).

```bash
cd backend
composer install
copy .env.example .env
php artisan key:generate
```

Ubah pengaturan `DB_DATABASE`, `DB_USERNAME`, dan `DB_PASSWORD` di file `.env`, lalu buat database kosong bernama sesuai `DB_DATABASE` (misalnya `donorku`).

```bash
php artisan migrate --seed
php artisan serve
```

API berjalan di `http://127.0.0.1:8000/api`. Agar permintaan yang lewat batas waktu otomatis menjadi kedaluwarsa, jalankan juga di terminal lain:

```bash
php artisan schedule:work
```

### Alternatif: impor script database

Sebagai ganti `php artisan migrate --seed`, struktur tabel dan data demo bisa diimpor langsung dari `docs/donorku.sql`:

```bash
mysql -u root -p < docs/donorku.sql
```

## Menjalankan frontend

Prasyarat: Flutter SDK dengan Dart 3.13 atau lebih baru.

```bash
cd frontend
flutter pub get
flutter run -d chrome
```

Alamat API bawaan adalah `http://127.0.0.1:8000/api`. Untuk alamat lain:

```bash
flutter run -d chrome --dart-define=API_URL=http://alamat-server/api
```

## Akun demo

Dibuat oleh seeder. Semua akun memakai kata sandi `password123`.

| Peran    | Email                 |
| -------- | --------------------- |
| Admin    | admin@donorku.test    |
| Pemohon  | pemohon@donorku.test  |
| Pendonor | pendonor@donorku.test |

## Teknologi

Flutter, Provider, Dio, Laravel 13, Laravel Sanctum, MySQL 8, OpenStreetMap.
