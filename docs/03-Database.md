# Desain Database & Kamus Data — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Modul memakai 8 tabel dari skema relasi gabungan FloodSense (Gambar 3.42 dan 3.44 proposal v12) di basis data MySQL 8 db\_floodsense. Nama tabel dan kolom di sini menjadi patokan migration Laravel.

## Daftar tabel dan urutan migration

Migration dijalankan sesuai urutan di bawah karena tabel di bawahnya punya foreign key ke tabel di atasnya. Tabel milik teman hanya diubah lewat migration tambahan (`add_..._to_...`) setelah disepakati, bukan dengan mengedit migration mereka.

| Urutan | Tabel | Pemilik | Yang dikerjakan modul ini |
| --- | --- | --- | --- |
| 1 | users | Teman satu tim (auth) | Tidak ada; pastikan kolom peran dan nomor\_telepon ada |
| 2 | sensor | Modul sensor | Migration tambahan: kolom api\_token |
| 3 | riwayat\_sensor | Modul sensor | Tidak ada; dipakai untuk membaca ketinggian air |
| 4 | profil\_relawan | Modul ini | Buat tabel |
| 5 | permintaan\_bantuan | Modul ini | Buat tabel |
| 6 | penugasan\_relawan | Modul ini | Buat tabel |
| 7 | riwayat\_status | Modul ini | Buat tabel |
| 8 | notifikasi | Modul ini | Buat tabel |

Jika tabel sensor dan riwayat\_sensor belum dibuat modul sensor saat Sprint 1 dimulai, buat dulu sesuai skema gabungan dan beri tahu pemiliknya agar tidak dibuat dua kali.

## Kamus data

Kolom bertanda PK adalah primary key auto increment, FK adalah foreign key. Kolom waktu memakai zona Asia/Jakarta.

### permintaan\_bantuan

| Kolom | Tipe | Null | Default | Keterangan |
| --- | --- | --- | --- | --- |
| id\_bantuan (PK) | INT UNSIGNED | Tidak | auto |  |
| id\_user (FK) | INT UNSIGNED | Tidak |  | Warga pengaju → users |
| id\_sensor (FK) | INT UNSIGNED | Ya | NULL | Sensor terdekat saat dikirim → sensor |
| kode\_permintaan | VARCHAR(15) | Tidak |  | FS-YYMM-NNNN, unik |
| jumlah\_orang | INT | Tidak |  | ≥ 1 |
| kondisi\_rentan | VARCHAR(100) | Ya | NULL | Daftar dipisah koma: lansia, anak, ibu\_hamil, disabilitas, sakit |
| kategori\_bantuan | VARCHAR(50) | Tidak |  | Daftar dipisah koma, yang pertama = kebutuhan utama |
| deskripsi | TEXT | Ya | NULL | Catatan warga |
| latitude | DECIMAL(10,8) | Tidak |  |  |
| longitude | DECIMAL(11,8) | Tidak |  |  |
| kecamatan | VARCHAR(50) | Tidak |  | Dari data kecamatan Kota Bandung |
| kelurahan | VARCHAR(50) | Ya | NULL |  |
| ketinggian\_air | DECIMAL(6,2) | Ya | NULL | cm, NULL = tidak ada data sensor (C4 = 0) |
| skor\_prioritas | DECIMAL(5,2) | Tidak | 0 | 0–100 |
| tingkat\_prioritas | VARCHAR(20) | Tidak |  | Darurat / Tinggi / Sedang |
| status\_bantuan | VARCHAR(20) | Tidak | Permintaan Diterima | Lihat nilai valid |
| dibuat\_pada | TIMESTAMP | Tidak | CURRENT\_TIMESTAMP | Dasar kriteria waktu tunggu |

### penugasan\_relawan

| Kolom | Tipe | Null | Default | Keterangan |
| --- | --- | --- | --- | --- |
| id\_penugasan (PK) | INT UNSIGNED | Tidak | auto | Satu baris per percobaan penugasan |
| id\_bantuan (FK) | INT UNSIGNED | Tidak |  | → permintaan\_bantuan |
| id\_user (FK) | INT UNSIGNED | Tidak |  | Relawan → users |
| jarak\_km | DECIMAL(6,2) | Tidak |  | Hasil Haversine |
| skor\_kecocokan | DECIMAL(5,2) | Tidak |  | 0–100 |
| status\_penugasan | VARCHAR(20) | Tidak | Menunggu Respons | Lihat nilai valid |
| waktu\_ditugaskan | TIMESTAMP | Tidak | CURRENT\_TIMESTAMP |  |
| waktu\_respon | TIMESTAMP | Ya | NULL | Saat relawan terima/tolak |
| waktu\_selesai | TIMESTAMP | Ya | NULL | Saat status Selesai |

### profil\_relawan

| Kolom | Tipe | Null | Default | Keterangan |
| --- | --- | --- | --- | --- |
| id\_relawan (PK) | INT UNSIGNED | Tidak | auto |  |
| id\_user (FK) | INT UNSIGNED | Tidak |  | → users, unik (1 akun 1 profil) |
| keahlian | VARCHAR(100) | Ya | NULL | Kategori yang dikuasai, dipisah koma |
| perlengkapan | VARCHAR(150) | Ya | NULL | Contoh: perahu karet, kotak P3K |
| kecamatan | VARCHAR(50) | Ya | NULL | Wilayah tugas |
| status\_ketersediaan | VARCHAR(20) | Tidak | Tidak Tersedia | Tersedia / Bertugas / Tidak Tersedia |
| latitude\_terkini | DECIMAL(10,8) | Ya | NULL | Dari GPS saat sakelar dinyalakan |
| longitude\_terkini | DECIMAL(11,8) | Ya | NULL |  |

### riwayat\_status

| Kolom | Tipe | Null | Default | Keterangan |
| --- | --- | --- | --- | --- |
| id\_riwayat (PK) | INT UNSIGNED | Tidak | auto |  |
| id\_bantuan (FK) | INT UNSIGNED | Tidak |  | → permintaan\_bantuan |
| id\_user (FK) | INT UNSIGNED | Ya | NULL | Pengubah; NULL = sistem |
| status | VARCHAR(20) | Tidak |  | Status baru |
| catatan | TEXT | Ya | NULL | Contoh: alasan relawan menolak |
| dibuat\_pada | TIMESTAMP | Tidak | CURRENT\_TIMESTAMP |  |

### notifikasi

| Kolom | Tipe | Null | Default | Keterangan |
| --- | --- | --- | --- | --- |
| id\_notifikasi (PK) | INT UNSIGNED | Tidak | auto |  |
| id\_user (FK) | INT UNSIGNED | Tidak |  | Penerima → users |
| pesan | VARCHAR(255) | Tidak |  | Memuat kode permintaan |
| sudah\_dibaca | BOOLEAN | Tidak | false |  |
| dibuat\_pada | TIMESTAMP | Tidak | CURRENT\_TIMESTAMP |  |

### Tabel milik tim yang dipakai

| Tabel | Kolom yang dibaca/ditulis modul ini |
| --- | --- |
| users | id\_user, nama\_lengkap, email, nomor\_telepon, alamat, peran |
| sensor | id\_sensor, nama\_lokasi, latitude, longitude, status\_perangkat, api\_token (VARCHAR(255), hash, kolom tambahan) |
| riwayat\_sensor | id\_sensor, ketinggian\_air (DECIMAL(6,2) cm), waktu\_catat; modul ini menulis baris baru lewat API sensor |

## Nilai yang valid

Kolom pilihan disimpan sebagai VARCHAR(20) mengikuti skema gabungan; nilainya divalidasi di Form Request Laravel dan disimpan sebagai konstanta di model, bukan diketik ulang di banyak tempat.

| Kolom | Nilai valid (tulisan persis) |
| --- | --- |
| users.peran | warga, relawan, admin |
| permintaan\_bantuan.status\_bantuan | Permintaan Diterima, Relawan Ditemukan, Dalam Perjalanan, Selesai |
| permintaan\_bantuan.tingkat\_prioritas | Darurat, Tinggi, Sedang |
| permintaan\_bantuan.kategori\_bantuan, profil\_relawan.keahlian | evakuasi, makanan, air\_bersih, obat, penyelamatan |
| permintaan\_bantuan.kondisi\_rentan | lansia, anak, ibu\_hamil, disabilitas, sakit |
| penugasan\_relawan.status\_penugasan | Menunggu Respons, Diterima, Ditolak, Kedaluwarsa, Selesai |
| profil\_relawan.status\_ketersediaan | Tersedia, Bertugas, Tidak Tersedia |

**Perpindahan status yang diizinkan**

| Dari | Ke | Oleh |
| --- | --- | --- |
| (baru) | Permintaan Diterima | Sistem saat warga mengirim |
| Permintaan Diterima | Relawan Ditemukan | Relawan menerima penugasan |
| Relawan Ditemukan | Dalam Perjalanan | Relawan |
| Dalam Perjalanan | Selesai | Relawan |

Selain empat baris di atas, `StatusService` menolak perubahan dengan kode 422. Penugasan berubah dari Menunggu Respons ke Diterima, Ditolak, atau Kedaluwarsa (5 menit tanpa respons), lalu Diterima ke Selesai bersamaan dengan permintaan.

## Index dan aturan relasi

Index dipilih dari query yang paling sering jalan: daftar permintaan aktif per status, penugasan aktif per relawan, dan pembacaan sensor terbaru.

| Tabel | Index | Alasan |
| --- | --- | --- |
| permintaan\_bantuan | UNIQUE (kode\_permintaan) | Lacak dengan kode |
| permintaan\_bantuan | (status\_bantuan, skor\_prioritas) | Daftar aktif urut prioritas, job hitung ulang |
| permintaan\_bantuan | (id\_user, status\_bantuan) | Cek satu permintaan aktif per warga |
| penugasan\_relawan | (id\_user, status\_penugasan) | Tugas aktif relawan, relawan sedang bertugas |
| penugasan\_relawan | (id\_bantuan) | Riwayat penugasan per permintaan |
| profil\_relawan | UNIQUE (id\_user); (status\_ketersediaan) | Satu profil per akun; filter kandidat |
| riwayat\_status | (id\_bantuan, dibuat\_pada) | Linimasa lacak |
| notifikasi | (id\_user, sudah\_dibaca) | Jumlah belum dibaca |
| riwayat\_sensor | (id\_sensor, waktu\_catat) | Pembacaan terbaru per sensor |

| Foreign key | ON DELETE | Alasan |
| --- | --- | --- |
| permintaan\_bantuan.id\_user → users | RESTRICT | Riwayat permintaan tidak boleh hilang |
| permintaan\_bantuan.id\_sensor → sensor | SET NULL | Sensor bisa dicopot tanpa menghapus permintaan |
| penugasan\_relawan.id\_bantuan → permintaan\_bantuan | CASCADE | Ikut terhapus bersama permintaannya |
| penugasan\_relawan.id\_user → users | RESTRICT |  |
| riwayat\_status.id\_bantuan → permintaan\_bantuan | CASCADE |  |
| riwayat\_status.id\_user → users | SET NULL |  |
| profil\_relawan.id\_user → users | CASCADE | Profil ikut terhapus bersama akun |
| notifikasi.id\_user → users | CASCADE |  |

Akun relawan atau warga tidak dihapus dari aplikasi; admin cukup menonaktifkannya (status Tidak Tersedia untuk relawan).

## Seeder

Seeder dibagi dua: data awal yang ikut ke server rilis, dan data uji yang hanya dijalankan di laptop atau saat UAT. Data uji memakai lokasi asli di Kota Bandung agar tangkapan layar di Bab IV terlihat nyata.

| Seeder | Isi | Jalan di rilis? |
| --- | --- | --- |
| AdminSeeder | 1–2 akun admin (email dan kata sandi dari .env) | Ya |
| SensorSimulasiSeeder | 3–5 sensor di titik Kota Bandung, nama berakhiran "(simulasi)", masing-masing dengan api\_token | Ya, selama sensor fisik belum ada |
| RelawanUjiSeeder | ≥ 10 akun relawan + profil di beberapa kecamatan, keahlian bervariasi, sebagian Tersedia | Tidak |
| WargaUjiSeeder | 5 akun warga | Tidak |
| PermintaanUjiSeeder | Permintaan contoh untuk vektor SAW di Rencana Pengujian (77 Darurat, 54 Tinggi, dan satu Sedang) | Tidak |

Data kecamatan dan kelurahan Kota Bandung memakai seeder yang sudah dibuat teman di repo. Jalankan data uji dengan `php artisan db:seed --class=DataUjiSeeder` (seeder pembungkus yang memanggil tiga seeder uji).
