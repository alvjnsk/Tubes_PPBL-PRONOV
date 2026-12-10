# Rencana Pengujian & Kasus Uji — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Pengujian dilakukan manual: black box di ponsel Android dan Postman, lalu UAT bersama teman sebagai warga, relawan, dan admin. Hasilnya dipakai untuk Bab IV dan mengisi kolom Status di Tabel 3.10 proposal.

## Strategi pengujian

Pengujian dilakukan bertahap dari kode terkecil sampai pengguna nyata.

| Tahap | Apa yang diuji | Alat | Kapan |
| --- | --- | --- | --- |
| Unit test backend | Perhitungan SAW, Haversine, pembuat kode FS-YYMM-NNNN, transisi status | PHPUnit (`php artisan test`) | Setiap fitur selesai |
| Feature test API | Setiap endpoint: kode 200/201/401/403/409/422 | PHPUnit + `RefreshDatabase` | Sebelum PR digabung |
| Uji manual API | Alur lengkap warga → relawan → selesai | Postman/Thunder Client (koleksi bersama) | Akhir tiap sprint |
| Widget test Flutter | Formulir 4 langkah, linimasa status | `flutter test` | Komponen penting saja |
| Black box | 14 kasus uji fungsional (BB-01–BB-14) | HP Android nyata + server lokal/ngrok | Sprint terakhir |
| UAT | Tugas nyata oleh warga, relawan, admin | Kuesioner Likert 1–5 | Setelah black box lulus |

**Lingkungan uji**

- Backend: Laravel di laptop atau hosting gratis, database `floodsense_test` terpisah.
- Scheduler dijalankan manual dengan `php artisan schedule:work` saat uji pencocokan ulang.
- HP Android minimal 2 unit (satu akun warga, satu akun relawan) agar alur bisa diuji bersamaan.

**Kriteria lulus**: semua kasus black box Berhasil, tidak ada bug kritis terbuka, UAT ≥ 61% (kategori Baik).

## Data uji

Data ini dibuat lewat seeder agar setiap anggota tim punya kondisi awal yang sama.

**Akun uji** (kata sandi semua: `password123`, hanya untuk lokal)

| Akun | Peran | Kondisi |
| --- | --- | --- |
| warga1@floodsense.test | Warga | Tanpa permintaan aktif |
| warga2@floodsense.test | Warga | Punya 1 permintaan aktif (untuk uji 409) |
| relawan1@floodsense.test | Relawan | Tersedia, keahlian evakuasi, ± 2 km dari lokasi uji |
| relawan2@floodsense.test | Relawan | Tersedia, keahlian makanan/obat, ± 7 km |
| relawan3@floodsense.test | Relawan | Tidak Tersedia |
| admin@floodsense.test | Admin | – |

**Sensor uji**

| Kode | Lokasi | Ketinggian air |
| --- | --- | --- |
| SNS-GDB-01 | Gedebage (-6.9567, 107.6935) | 60 cm |
| SNS-BJS-01 | Bojongsoang (-6.9800, 107.6350) | 20 cm |

**Vektor uji SAW** (hasil yang diharapkan)

| No | Input | Skor | Level |
| --- | --- | --- | --- |
| 1 | Sama persis dengan contoh perhitungan pertama di Desain Teknis | 77 | Darurat |
| 2 | Sama persis dengan contoh perhitungan kedua di Desain Teknis | 54 | Tinggi |
| 3 | 1 orang, tanpa kondisi rentan, air\_bersih, air 10 cm, baru masuk | < 45 | Sedang |

Vektor 1 dan 2 menguji angka pasti. Vektor 3 cukup menguji levelnya. Ketiganya jadi unit test `SawServiceTest`.

## Kasus uji black box

Urutan dan nomor mengikuti Tabel 3.10 proposal; cocokkan kolom FR dengan tabel itu bila ada perbedaan. Kolom Hasil diisi saat pengujian (Berhasil/Gagal).

| ID | Skenario | Langkah | Hasil yang diharapkan | Hasil |
| --- | --- | --- | --- | --- |
| BB-01 | Registrasi warga | Isi nama, email, HP, sandi → Daftar | Akun dibuat, masuk ke Beranda warga |  |
| BB-02 | Login salah sandi | Masukkan sandi salah | Pesan "Email atau kata sandi salah" |  |
| BB-03 | Kirim permintaan lengkap | warga1, isi 4 langkah sesuai vektor 1 → Kirim | Kode FS-YYMM-NNNN tampil, skor 77, Darurat, status Permintaan Diterima |  |
| BB-04 | Validasi formulir | Lewati pilihan kategori | Tombol Lanjut mati / pesan wajib pilih |  |
| BB-05 | Permintaan ganda | warga2 kirim permintaan baru | Dialog 409 "masih punya permintaan aktif" |  |
| BB-06 | Lacak dengan kode | Buka Lacak dari Login, masukkan kode | Linimasa status tampil tanpa login |  |
| BB-07 | Lacak kode salah | Masukkan kode acak | "Kode tidak ditemukan" |  |
| BB-08 | Pencocokan relawan | Setelah BB-03, buka akun relawan1 | Penugasan baru muncul dengan hitung mundur 5 menit; relawan3 tidak menerima |  |
| BB-09 | Relawan menerima | relawan1 → Ambil Tugas | Status warga jadi Relawan Ditemukan; relawan1 jadi Bertugas |  |
| BB-10 | Relawan menolak | Ulangi BB-03, relawan1 → Tolak | Penugasan Ditolak; sistem menawarkan ke relawan berikutnya |  |
| BB-11 | Waktu respons habis | Biarkan penugasan 5 menit, jalankan scheduler | Status Kedaluwarsa, ditawarkan ke relawan lain (radius 10 km bila perlu) |  |
| BB-12 | Perjalanan dan selesai | relawan1 → Berangkat → Selesai | Status warga Dalam Perjalanan lalu Selesai; relawan1 kembali Tersedia |  |
| BB-13 | Dashboard admin | Login admin, buka Dashboard dan Daftar | Daftar urut skor tertinggi; peringatan untuk permintaan > 10 menit tanpa relawan |  |
| BB-14 | Data sensor masuk | POST /sensor/readings dengan token sah, lalu tanpa token | 201 lalu 401; ketinggian air dipakai di skor C4 |  |

## User Acceptance Test (UAT)

**Responden**: 10 warga, 5 relawan, 2 admin/koordinator (total 17).

**Tugas yang dikerjakan responden**

| Peran | Tugas |
| --- | --- |
| Warga | Kirim permintaan bantuan, salin kode, lacak status sampai Selesai |
| Relawan | Lengkapi profil, nyalakan Tersedia, ambil tugas, ubah status sampai Selesai |
| Admin | Cari permintaan dengan skor tertinggi, buka detailnya, nonaktifkan satu relawan |

**Kuesioner** (skala 1 = Sangat Tidak Setuju sampai 5 = Sangat Setuju)

1. Aplikasi mudah dipakai tanpa diajari.
2. Formulir permintaan bantuan cepat diisi.
3. Status bantuan mudah dipahami.
4. Informasi penugasan cukup untuk memutuskan berangkat (relawan).
5. Urutan prioritas permintaan masuk akal (admin/relawan).
6. Tampilan aplikasi jelas dan tidak membingungkan.
7. Saya akan memakai aplikasi ini saat banjir.

**Rumus**

Skor aktual = jumlah semua jawaban. Skor ideal = 5 × jumlah pertanyaan × jumlah responden.

Persentase = (skor aktual ÷ skor ideal) × 100%.

| Persentase | Kategori |
| --- | --- |
| 0–20% | Sangat Kurang |
| 21–40% | Kurang |
| 41–60% | Cukup |
| 61–80% | Baik |
| 81–100% | Sangat Baik |

Target: ≥ 61%. Pertanyaan 4 hanya untuk relawan dan 5 untuk admin/relawan, jadi hitung skor ideal per pertanyaan sesuai jumlah yang menjawab.

## Pengukuran kriteria keberhasilan

KK-01 sampai KK-11 di proposal diukur dengan cara berikut. Sesuaikan bunyi kriteria dengan tabel di proposal bila berbeda.

| Kriteria | Cara mengukur | Bukti |
| --- | --- | --- |
| Fungsi utama berjalan | Semua BB-01–BB-14 Berhasil | Tabel black box terisi |
| Prioritas konsisten | 3 vektor SAW lulus unit test | Tangkapan `php artisan test` |
| Waktu kirim permintaan | Stopwatch dari buka formulir sampai kode tampil, 5 kali | Rata-rata ≤ 2 menit |
| Respons API | Waktu respons di Postman untuk POST /permintaan, 10 kali | Rata-rata ≤ 2 detik |
| Pencocokan relawan | Waktu dari kirim sampai penugasan muncul di HP relawan | ≤ 1 menit (polling 30 detik) |
| Pengalihan otomatis | BB-10 dan BB-11 Berhasil | Riwayat penugasan di Detail admin |
| Status terlacak | 4 status tercatat di `riwayat_status` untuk satu permintaan | Tangkapan tabel database |
| Lacak tanpa login | BB-06 Berhasil | Tangkapan layar |
| Keamanan akses | Akun warga memanggil endpoint admin → 403 | Feature test |
| Data sensor dipakai | BB-14 Berhasil, skor C4 berubah saat air diubah | Dua tangkapan rincian skor |
| Penerimaan pengguna | UAT ≥ 61% | Rekap kuesioner |
