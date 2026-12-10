# Desain Teknis Sistem — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Modul dibangun sebagai aplikasi Android Flutter yang memanggil REST API Laravel dengan token Sanctum, data di MySQL, dan logika SAW serta pencocokan relawan di kelas service terpisah. Dokumen ini turunan dari PRD dan proposal v12.

## Arsitektur

&#91;embedded content: arsitektur modul · aplikasi, API, basis data, sensor\]

Aplikasi Flutter tidak pernah mengakses database langsung; semua lewat REST API. Sensor (atau simulator) mengirim data ke endpoint yang sama, dan peta memuat ubin langsung dari OpenStreetMap.

## Stack dan versi

Semua perangkat lunak gratis dan sumber terbuka. Versi minimum mengikuti Tabel 3.7 dan 3.9 proposal.

| Lapisan | Teknologi | Versi | Kegunaan |
| --- | --- | --- | --- |
| Aplikasi mobile | Flutter + Dart | Flutter 3.x | Satu aplikasi Android untuk warga, relawan, admin |
| Peta | flutter\_map + OpenStreetMap | flutter\_map 7.x | Peta, penanda permintaan, titik sensor |
| Lokasi | geolocator + geocoding | terbaru | GPS ponsel dan alamat dari koordinat |
| HTTP dan state | dio, provider (atau riverpod jika tim sudah pakai) | terbaru | Panggil API, simpan token, kelola state |
| Penyimpanan token | flutter\_secure\_storage | terbaru | Simpan token Sanctum dengan aman |
| Backend | Laravel (PHP 8.2+) | 11 atau lebih baru | REST API berpola MVC |
| Autentikasi | Laravel Sanctum | bawaan Laravel | Token per pengguna |
| Basis data | MySQL | 8.0 | db\_floodsense, dipakai bersama tim |
| Penjadwal | Laravel Scheduler + cron | bawaan | Hitung ulang skor dan coba ulang rekomendasi tiap 5 menit |
| Alat bantu | Postman, Git/GitHub, Android Studio, Laragon/XAMPP | terbaru | Uji API, kolaborasi, emulator, server lokal |

Nama paket state di Flutter disamakan dengan yang sudah dipakai tim di repo; jika belum ada, pakai provider karena paling sederhana.

## Struktur proyek Laravel

Controller hanya menerima request dan mengembalikan respons; semua perhitungan ada di Service agar bisa diuji terpisah (KK-02, KK-04). File di bawah adalah milik modul ini di repo tim.

```
app/
  Http/
    Controllers/Api/
      PermintaanController.php      # kirim, daftar milik warga, detail
      LacakController.php           # lacak publik dengan kode
      RelawanProfilController.php   # profil dan ketersediaan relawan
      PenugasanController.php       # daftar tugas, terima, tolak, ubah status
      PetaController.php            # penanda permintaan + sensor
      NotifikasiController.php
      SensorReadingController.php   # POST /api/sensor/readings
      Admin/
        DashboardController.php
        AdminPermintaanController.php
        AdminRelawanController.php
        SensorManualController.php
        RekapController.php
    Middleware/
      EnsureRole.php                # role:warga | role:relawan | role:admin
      SensorTokenAuth.php           # cek api_token sensor
    Requests/                        # validasi input (StorePermintaanRequest, dst.)
    Resources/                       # bentuk JSON respons (PermintaanResource, dst.)
  Models/
    User.php  ProfilRelawan.php  PermintaanBantuan.php  PenugasanRelawan.php
    RiwayatStatus.php  Notifikasi.php  Sensor.php  RiwayatSensor.php
  Services/
    PrioritasService.php            # hitung skor SAW + level
    PencocokanService.php           # Haversine, filter, urutkan, buat penugasan
    StatusService.php               # ubah status sesuai alur + tulis riwayat
    NotifikasiService.php
    SensorService.php               # cari sensor terdekat dan pembacaan terbaru
    KodePermintaanService.php       # FS-YYMM-NNNN
  Console/Commands/
    SimulasiSensor.php              # php artisan sensor:simulasi --skenario=...
  Jobs/
    HitungUlangPrioritas.php        # tiap 5 menit
    CobaUlangRekomendasi.php        # tiap 5 menit + batas respons relawan
database/
  migrations/  seeders/
routes/
  api.php
routes/console.php                  # jadwal scheduler (Laravel 11)
```

Model Laravel diberi nama tunggal seperti biasa, tetapi `$table` dan `$primaryKey` diisi sesuai skema gabungan, misalnya `protected $table = 'permintaan_bantuan'; protected $primaryKey = 'id_bantuan';`. Kolom waktu memakai `dibuat_pada`, jadi atur `const CREATED_AT = 'dibuat_pada';` dan `const UPDATED_AT = null;` jika tabel tidak punya kolom pembaruan.

## Struktur proyek Flutter

Folder dibagi per fitur supaya bagian modul ini tidak bentrok dengan modul teman. Semua panggilan API lewat satu `ApiClient` yang menempelkan token dan menangani error 401/422/500.

```
lib/
  core/
    api_client.dart          # dio + base URL + token Sanctum
    auth_storage.dart        # flutter_secure_storage
    constants.dart           # warna status, warna prioritas, interval polling
    widgets/                 # StatusChip, PrioritasBadge, EmptyState, ErrorState
  features/
    permintaan/              # MODUL INI (warga)
      data/permintaan_repository.dart
      models/permintaan.dart
      screens/minta_bantuan_screen.dart       # formulir 4 langkah
      screens/permintaan_terkirim_screen.dart
      screens/lacak_screen.dart
      screens/riwayat_permintaan_screen.dart
    relawan/                 # MODUL INI (relawan)
      screens/beranda_relawan_screen.dart
      screens/detail_penugasan_screen.dart
      screens/tugas_aktif_screen.dart
      screens/profil_relawan_screen.dart
    admin_bantuan/           # MODUL INI (admin)
      screens/dashboard_bantuan_screen.dart
      screens/daftar_permintaan_screen.dart
      screens/detail_permintaan_admin_screen.dart
      screens/kelola_relawan_screen.dart
    peta/screens/peta_permintaan_screen.dart
    notifikasi/screens/notifikasi_screen.dart
  main.dart
```

**Polling:** layar Tugas Aktif, Lacak, dan ikon notifikasi mengambil ulang data tiap 30 detik selama layar terbuka *(usulan)*; timer dihentikan saat layar ditutup agar hemat baterai dan kuota.

**Base URL:** emulator Android memakai `http://10.0.2.2:8000/api`; ponsel fisik memakai IP laptop di jaringan yang sama, misalnya `http://192.168.1.10:8000/api`, disimpan di satu konstanta.

## Alur proses utama di backend

Tiga proses inti dijalankan dalam transaksi database agar data tidak setengah tersimpan. Urutannya sama dengan sequence diagram SD-04, SD-07, dan SD-08 di proposal.

**Kirim permintaan (`POST /api/permintaan`)**

1. `StorePermintaanRequest` memvalidasi isian dan memastikan warga tidak punya permintaan aktif lain.
2. `SensorService` mencari sensor aktif terdekat (≤ 3 km, pembacaan ≤ 15 menit) dan mengambil ketinggian air terbarunya; jika tidak ada, nilai C4 = 0.
3. `PrioritasService` menghitung skor SAW dan level; `KodePermintaanService` membuat kode FS-YYMM-NNNN.
4. Data disimpan ke `permintaan_bantuan` berstatus **Permintaan Diterima** dan satu baris ditulis ke `riwayat_status`.
5. `PencocokanService::rekomendasikan()` dipanggil (lihat di bawah), lalu API mengembalikan kode, skor, dan level.

**Rekomendasi relawan (`PencocokanService`)**

1. Ambil relawan dengan `status_ketersediaan = Tersedia`, profil lengkap, keahlian mencakup kebutuhan utama, dan belum pernah menolak permintaan ini.
2. Hitung jarak Haversine; buang yang > 5 km (jika kosong, perluas sekali ke 10 km).
3. Urutkan dari jarak terdekat, hitung skor kecocokan, buat satu baris `penugasan_relawan` berstatus Menunggu Respons untuk relawan teratas, kirim notifikasi.
4. Jika tidak ada kandidat: kirim notifikasi ke semua admin, permintaan tetap Permintaan Diterima, job berikutnya mencoba lagi.

**Job terjadwal (tiap 5 menit, `routes/console.php`)**

- `HitungUlangPrioritas`: hitung ulang skor semua permintaan berstatus Permintaan Diterima (waktu tunggu bertambah).
- `CobaUlangRekomendasi`: penugasan yang 5 menit tanpa respons diubah menjadi Kedaluwarsa lalu dicarikan relawan berikutnya; permintaan tanpa penugasan aktif direkomendasikan ulang.
- `sensor:simulasi` (hanya di mode pengembangan) mengirim data sensor simulasi.

Di laptop, jalankan `php artisan schedule:work` agar job berjalan tanpa cron.

## Keamanan, konfigurasi, dan cara menjalankan

**Keamanan**

- Kata sandi di-hash bawaan Laravel; token Sanctum dibuat saat login dan dihapus saat logout.
- Setiap rute diberi middleware `auth:sanctum` + `role:<peran>`; data warga lain tidak pernah dikembalikan (cek kepemilikan di controller).
- Nomor HP dan lokasi lengkap warga hanya dikirim ke admin dan relawan yang penugasannya berstatus Diterima.
- Token sensor disimpan dalam bentuk hash di `sensor.api_token`; request sensor dicek oleh `SensorTokenAuth`.
- Semua input lewat Form Request; koordinat dicek berada di dalam Kota Bandung.
- Rilis memakai HTTPS (Let's Encrypt); di laptop cukup HTTP.

**Variabel .env tambahan modul**

```
APP_TIMEZONE=Asia/Jakarta
FS_RADIUS_RELAWAN_KM=5
FS_RADIUS_RELAWAN_MAX_KM=10
FS_RADIUS_SENSOR_KM=3
FS_SENSOR_MAX_UMUR_MENIT=15
FS_BATAS_RESPON_MENIT=5
FS_INTERVAL_ULANG_MENIT=5
FS_MODE_SIMULASI_SENSOR=true
```

Angka di atas adalah usulan di PRD; dibaca lewat `config/floodsense.php` supaya mudah diubah tanpa mengubah kode.

**Menjalankan di laptop**

1. `git pull` repo tim, lalu `composer install` dan salin `.env.example` ke `.env`.
2. Buat database `db_floodsense` di Laragon/XAMPP, isi `DB_*` di `.env`.
3. `php artisan migrate --seed` (tabel + data awal + data uji).
4. `php artisan serve --host=0.0.0.0` agar bisa diakses ponsel di jaringan yang sama.
5. Terminal kedua: `php artisan schedule:work`.
6. Di folder Flutter: `flutter pub get`, atur base URL, lalu `flutter run` ke emulator atau ponsel.
