# PRD Modul Permintaan Bantuan & Relawan — FloodSense

Dec 8, 2026 · @L

## Ringkasan

Modul ini membuat relawan tahu **siapa yang butuh bantuan, di mana lokasinya, apa kebutuhannya, seberapa darurat, dan siapa yang menanganinya**, sementara warga bisa melacak status permintaannya sendiri. Wilayahnya Kota Bandung. Modul ini bagian dari aplikasi *mobile* FloodSense: aplikasi Android dibangun dengan Flutter dan terhubung ke REST API Laravel + MySQL, dikerjakan satu tim. PRD ini mengikuti proposal revisi v12.

**Masalah utama:** relawan kesulitan menemukan warga yang membutuhkan bantuan serta mengetahui kebutuhan mereka secara lengkap dan *real-time*.

**Tujuan produk**

1. Warga bisa mengirim permintaan bantuan yang lengkap (lokasi, jumlah orang, kondisi, kebutuhan) dari aplikasi dalam satu formulir singkat.
2. Setiap permintaan otomatis diberi skor dan level prioritas (Darurat, Tinggi, Sedang) dengan metode SAW.
3. Sistem langsung merekomendasikan relawan yang tersedia, sesuai kebutuhan, dan paling dekat, tanpa menunggu verifikasi admin.
4. Warga, relawan, dan admin melihat status yang sama dan tercatat di riwayat.

**Ukuran keberhasilan (dari Tabel 3.3 proposal)**

| Kode | Ukuran | Target |
| --- | --- | --- |
| KK-01 | Kasus uji *black box* berprioritas Must yang PASS (uji manual di ponsel) | 100% |
| KK-02 | Skor dan level prioritas sistem sama dengan hitungan manual | 100% |
| KK-03 | Level prioritas sama dengan penilaian relawan/BPBD | ≥ 80% |
| KK-04 | Rekomendasi relawan memenuhi syarat (tersedia, jenis sesuai, terdekat) | 100% |
| KK-05 | Permintaan yang mendapat relawan dibanding simulasi manual | Lebih tinggi |
| KK-06 | Waktu dari permintaan dikirim sampai penugasan pertama terkirim | ≤ 1 menit |
| KK-07 | Waktu dari permintaan dikirim sampai relawan menerima tugas | ≤ 15 menit |
| KK-08 | Data air berasal dari sensor terdekat dan pembacaan terbaru | Usia ≤ 1 interval kirim |
| KK-09 | Status sama di layar warga, relawan, admin, dan riwayat | 100% |
| KK-10 | Waktu muat layar peta di jaringan seluler (Flutter DevTools) | ≤ 3 detik |
| KK-11 | Hasil UAT kategori Baik atau Sangat Baik | ≥ 61% |

**Status saat ini:** registrasi dan login untuk peran warga, relawan, dan admin sudah ada di repo tim, data kecamatan Kota Bandung sudah tersedia, dan tim sepakat pindah ke Flutter + REST API. Fitur inti modul ini belum dikerjakan.

## Pengguna dan hak akses

Modul ini punya tiga peran manusia dan satu perangkat keras. Semua peran memakai aplikasi Android yang sama; menu menyesuaikan peran. Setiap *endpoint* API dibatasi per peran lewat token Sanctum dan *middleware*.

| Peran | Siapa | Kebutuhan utama |
| --- | --- | --- |
| Warga | Warga terdampak banjir di Kota Bandung (persona Nayla) | Minta bantuan cepat dan tahu bantuannya sudah sampai mana |
| Relawan | Relawan komunitas atau organisasi (persona Arkan) | Tahu lokasi, kebutuhan, dan urgensi sebelum berangkat |
| Admin/Koordinator | Petugas BPBD Kota Bandung (persona Rafi) | Memantau penanganan, mengelola relawan, turun tangan jika belum ada relawan |
| Sensor IoT | Perangkat keras sensor ketinggian air milik tim (bukan bagian sistem) | Mengirim data ketinggian air lewat API bertoken |

**Matriks hak akses**

| Fitur | Tamu | Warga | Relawan | Admin |
| --- | --- | --- | --- | --- |
| Lacak permintaan dengan kode | Ya | Ya | – | – |
| Kirim permintaan bantuan | – | Ya | – | – |
| Lihat permintaan sendiri dan riwayatnya | – | Ya | – | – |
| Atur status tersedia dan profil relawan | – | – | Ya | – |
| Lihat penugasan, terima atau tolak tugas | – | – | Hanya tugas miliknya | – |
| Ubah status penanganan | – | – | Hanya tugas yang diterimanya | – |
| Lihat no. HP dan lokasi lengkap warga | – | – | Setelah menerima tugas | Ya |
| Peta permintaan | – | – | Ya | Ya |
| Dashboard dan daftar semua permintaan | – | – | – | Ya |
| Kelola data relawan | – | – | – | Ya |

Layar lacak untuk tamu hanya menampilkan status, linimasa, nama depan relawan, dan perkiraan waktu tiba. Data pribadi warga tidak ditampilkan di layar itu. Admin tidak memverifikasi atau menolak permintaan.

## Ruang lingkup

Modul ini mengerjakan alur dari permintaan dikirim sampai bantuan selesai, di sisi API Laravel dan layar Flutter. Sensor fisik, peringatan dini, dan login dikerjakan pihak lain dan hanya dipakai lewat integrasi.

| Bagian | Status | Pemilik |
| --- | --- | --- |
| Registrasi dan login API (token Sanctum) | Ada, perlu dicek versi API-nya | Teman satu tim |
| Data kecamatan dan kelurahan Kota Bandung | Selesai | Teman satu tim |
| Pembatasan akses per peran (*middleware*) | Perlu dicek, dibuat jika belum ada | Modul ini |
| Profil relawan dan status tersedia | Belum | Modul ini |
| Permintaan bantuan, lokasi di peta, kategori | Belum | Modul ini |
| API penerima data sensor | Belum | Modul ini; sensor fisik belum ada, data disimulasikan |
| Skor SAW dan level prioritas | Belum | Modul ini |
| Rekomendasi dan penugasan relawan otomatis | Belum | Modul ini |
| Status penanganan, lacak, riwayat, notifikasi | Belum | Modul ini |
| Dashboard, peta, kelola relawan (admin) | Belum | Modul ini |
| Layar Flutter warga, relawan, admin untuk modul ini | Belum | Modul ini |
| Peringatan dini dan klasifikasi risiko | Di luar modul ini | Modul Informasi & Peringatan Dini |

**Tidak termasuk:** model *machine learning*, verifikasi permintaan oleh admin, versi web, pembuatan perangkat sensor, pengiriman logistik, navigasi rute *turn-by-turn* (relawan diarahkan ke Google Maps), notifikasi WhatsApp/SMS otomatis, dan wilayah di luar Kota Bandung.

**Mode pengembangan:** selama sensor fisik belum terpasang, data ketinggian air dikirim simulator dan input manual admin lewat *endpoint* yang sama dengan sensor asli, jadi nanti tinggal diganti tanpa mengubah fitur lain. Data lainnya memakai data asli (kecamatan/kelurahan Kota Bandung, koordinat sebenarnya, relawan dan permintaan dari responden uji) agar hasilnya bisa ditampilkan di Bab IV.

## Fitur dan user story

Enam fitur inti menjawab enam submasalah di Tabel 1.1 proposal; empat fitur pendukung membuat alurnya berjalan. Setiap *acceptance criteria* dipakai sebagai kasus uji *black box* (Tabel 3.10 proposal).

| ID | Fitur | FR | Prioritas |
| --- | --- | --- | --- |
| F1 | Minta bantuan darurat | FR-02 | Must |
| F2 | Lokasi permintaan di peta | FR-02, FR-04 | Must |
| F3 | Kategori kebutuhan | FR-03 | Must |
| F4 | Prioritas permintaan (SAW) | FR-06 | Must |
| F5 | Rekomendasi dan penugasan relawan | FR-07, FR-08 | Must |
| F6 | Tracking permintaan | FR-09, FR-10, FR-11 | Must |
| F7 | Profil dan ketersediaan relawan | FR-13 | Should |
| F8 | API data ketinggian air | FR-05 | Must |
| F9 | Notifikasi | FR-14 | Could |
| F10 | Dashboard, peta, dan kelola relawan (admin) | FR-04, FR-12, FR-13 | Should |

### F1 Minta bantuan darurat

Sebagai warga, saya ingin mengirim permintaan bantuan dari aplikasi dalam satu formulir singkat agar bantuan datang tanpa harus menghubungi banyak pihak.

- Tombol Minta Bantuan Darurat tampil besar di beranda warga.
- Formulir terdiri dari 4 langkah: lokasi, kategori, jumlah orang, kondisi; catatan opsional.
- Lokasi, minimal satu kategori, dan jumlah orang ≥ 1 wajib diisi; jika kosong, muncul pesan di kolom yang salah dan data tidak terkirim.
- Setelah dikirim, sistem membuat kode unik, status **Permintaan Diterima**, menghitung skor, langsung menjalankan rekomendasi relawan (F5), lalu menampilkan layar Permintaan Terkirim berisi kode, skor, dan level.
- Satu warga hanya boleh punya satu permintaan aktif; permintaan baru ditolak dengan pesan dan tautan ke permintaan yang masih aktif.

### F2 Lokasi permintaan di peta

Sebagai warga, saya ingin menandai lokasi saya di peta agar relawan tahu persis harus ke mana.

- Tombol Pakai lokasi saya mengisi koordinat dari GPS ponsel (geolocator); jika izin lokasi ditolak, warga tetap bisa menggeser pin di flutter\_map.
- Alamat, kelurahan, dan kecamatan ditampilkan di bawah peta setelah pin dipilih.
- Lokasi di luar batas Kota Bandung ditolak dengan pesan.
- Relawan dan admin melihat permintaan sebagai penanda berwarna sesuai level prioritas.

### F3 Kategori kebutuhan

Sebagai relawan, saya ingin tahu jenis bantuan yang dibutuhkan agar membawa perlengkapan yang tepat.

- Pilihan kategori: Evakuasi, Makanan, Air Bersih, Obat, Penyelamatan; bisa lebih dari satu, disimpan di kolom kategori\_bantuan.
- Kategori dengan nilai tertinggi di Tabel 3.5 dipakai sebagai kebutuhan utama, sisanya tambahan.
- Kebutuhan utama dan tambahan tampil di kartu penugasan relawan dan detail permintaan admin.

### F4 Prioritas permintaan

Sebagai relawan dan admin, saya ingin permintaan diurutkan otomatis dari yang paling mendesak agar yang darurat ditangani lebih dulu.

- Skor dihitung saat permintaan dikirim dan dihitung ulang tiap 5 menit oleh *scheduler* selama status Permintaan Diterima (kriteria waktu tunggu naik).
- Skor dan level sama dengan hitungan manual memakai bobot Tabel 3.5 (KK-02).
- Jika data sensor tidak tersedia, nilai C4 = 0 dan permintaan tetap tersimpan.
- Detail permintaan menampilkan kontribusi tiap kriteria, total 0–100.

### F5 Rekomendasi dan penugasan relawan

Sebagai warga, saya ingin permintaan saya langsung diteruskan ke relawan terdekat tanpa menunggu diperiksa petugas. Sebagai relawan, saya ingin menerima atau menolak tugas sesuai kemampuan saya.

- Rekomendasi berjalan otomatis begitu permintaan tersimpan; tidak ada langkah verifikasi admin.
- Kandidat hanya berisi relawan yang memenuhi syarat (Aturan bisnis) dan diurutkan dari jarak terdekat (KK-04).
- Penugasan dikirim ke relawan teratas; relawan melihat skor, kebutuhan, jarak, perkiraan waktu tempuh, dan ketinggian air sebelum memutuskan.
- Jika relawan menolak atau tidak merespons dalam batas waktu, penugasan otomatis pindah ke relawan berikutnya dan penolakan dicatat.
- Jika tidak ada relawan yang memenuhi syarat, admin mendapat notifikasi, permintaan tetap berstatus Permintaan Diterima, dan sistem mencoba lagi tiap 5 menit.
- Relawan yang sedang bertugas tidak masuk daftar rekomendasi lain.

### F6 Tracking permintaan

Sebagai warga, saya ingin melihat perkembangan permintaan saya agar tidak perlu menelepon untuk menanyakannya.

- Layar lacak bisa dibuka tanpa login dengan kode permintaan.
- Linimasa menampilkan setiap status beserta waktunya; status Relawan Ditemukan dan sesudahnya menampilkan nama relawan dan perkiraan waktu tiba.
- Relawan hanya bisa memajukan status sesuai alur (tidak bisa mundur atau melompat).
- Setiap perubahan status tercatat di riwayat\_status dengan pengubah dan waktunya, dan tampil sama di layar warga, relawan, dan admin (KK-09).

### F7 Profil dan ketersediaan relawan

- Setelah registrasi, relawan wajib melengkapi kecamatan, keahlian (dari 5 kategori), dan perlengkapan sebelum bisa menerima tugas.
- Sakelar Tersedia menerima tugas mengubah status\_ketersediaan seketika.
- latitude\_terkini dan longitude\_terkini diperbarui dari GPS saat sakelar dinyalakan dan saat membuka beranda.

### F8 API data ketinggian air

- Sensor mengirim data ke *endpoint* bertoken; token salah ditolak dengan kode 401.
- Data disimpan ke riwayat\_sensor, dan sensor terdekat dicari dari koordinat permintaan (KK-08).
- Data dari sensor tak dikenal atau nilai di luar rentang 0–500 cm ditolak dengan kode 422.

Sensor fisik belum tersedia, jadi data dikirim simulator lewat *endpoint* yang sama.

- Seeder membuat 3–5 sensor simulasi di titik Kota Bandung (misalnya Cikapundung Viaduct, Teras Cikapundung, Braga), namanya berakhiran "(simulasi)".
- Perintah `php artisan sensor:simulasi --skenario=normal|banjir|surut` mengirim data semua sensor simulasi ke `POST /api/sensor/readings`, sekali jalan atau tiap 5 menit lewat *scheduler*.
- Skenario banjir menaikkan air bertahap sampai sekitar 110 cm; skenario surut menurunkannya sampai di bawah 10 cm.
- Admin bisa mengisi ketinggian air satu sensor secara manual dari layar admin, untuk demo dan pengujian.

### F9 Notifikasi

- Notifikasi dibuat di dalam aplikasi untuk: relawan ditemukan, dalam perjalanan, selesai (warga); tugas baru dan tugas dialihkan (relawan); belum ada relawan tersedia (admin).
- Aplikasi mengambil notifikasi baru secara berkala (*polling*); ikon lonceng menampilkan jumlah yang belum dibaca, bisa difilter Semua, Belum dibaca, Peringatan.

### F10 Dashboard, peta, dan kelola relawan

- Dashboard menampilkan jumlah permintaan per status hari ini, jumlah permintaan aktif per level, dan peringatan permintaan yang belum mendapat relawan.
- Peta admin menampilkan semua permintaan aktif dengan filter level dan pencarian kode atau kelurahan.
- Detail permintaan admin menampilkan relawan yang direkomendasikan beserta status tanggapannya, dan tombol Hubungi Relawan (telepon/WhatsApp) jika belum ada yang menerima.
- Admin bisa menambah, menonaktifkan, dan memfilter relawan berdasarkan status.
- Tombol Rekap mengunduh daftar permintaan dalam rentang tanggal sebagai CSV.

## Aturan bisnis

Skor SAW mengikuti Tabel 3.5 proposal v12 (lima kriteria, tanpa model ML). Angka yang ditandai *usulan* belum ada di proposal dan perlu disepakati tim sebelum dikoding.

### Skor prioritas (SAW)

Setiap kriteria diberi nilai x dari 1 sampai 5 (0 jika datanya tidak tersedia), dibagi nilai maksimum 5, lalu dikalikan bobotnya.

```latex
V = \sum_{j=1}^{5} w_j \cdot \frac{x_j}{5}, \qquad \text{skor} = 100 \cdot V
```

| Kode | Kriteria | Bobot | Nilai x |
| --- | --- | --- | --- |
| C1 | Jumlah orang | 0,15 | 1 orang = 1; 2–3 = 2; 4–6 = 3; 7–10 = 4; > 10 = 5 |
| C2 | Kondisi rentan | 0,25 | tidak ada = 1; satu kondisi = 3; dua atau lebih = 5 |
| C3 | Kategori kebutuhan | 0,25 | makanan = 1; air bersih = 2; obat = 3; evakuasi = 4; penyelamatan = 5 (ambil yang tertinggi) |
| C4 | Ketinggian air sensor terdekat | 0,20 | < 10 cm = 1; 10–30 = 2; 31–50 = 3; 51–80 = 4; > 80 = 5; tidak ada data = 0 |
| C5 | Waktu tunggu sejak dikirim | 0,15 | < 15 menit = 1; 15–30 = 2; 31–60 = 3; 61–120 = 4; > 120 = 5 |

**Level:** Darurat jika skor ≥ 70; Tinggi jika 45–69; Sedang jika < 45. Permintaan dengan kategori Penyelamatan selalu Darurat, skornya tetap disimpan untuk urutan.

**Contoh:** FS-2611-0042, dua kondisi rentan (25), evakuasi (20), air 85 cm (20), lima orang (9), tunggu 3 menit (3) = 77, Darurat. Contoh di proposal: 3 orang, satu kondisi rentan, obat, air 40 cm, tunggu 20 menit = 54, Tinggi. Dua contoh ini dipakai sebagai kasus uji KK-02.

**Kapan dihitung:** saat permintaan dikirim, lalu diulang tiap 5 menit selama status Permintaan Diterima. Skor dibekukan saat relawan menerima tugas.

**Sensor terdekat:** sensor aktif dalam radius 3 km dengan pembacaan terakhir ≤ 15 menit *(usulan)*. Tidak ada yang memenuhi berarti C4 = 0. Nilai ketinggian air yang dipakai disimpan ke permintaan\_bantuan.ketinggian\_air.

### Pencocokan relawan

Relawan masuk daftar rekomendasi hanya jika memenuhi semua syarat berikut:

- status\_ketersediaan Tersedia dan tidak sedang memegang tugas lain.
- Profil lengkap (kecamatan, keahlian, lokasi terkini).
- Keahlian mencakup kategori kebutuhan utama permintaan.
- Jarak Haversine ke lokasi permintaan ≤ 5 km *(usulan)*; jika kosong, radius diperluas sekali ke 10 km.

Daftar diurutkan dari jarak terdekat (KK-04); jika jaraknya sama, yang menguasai lebih banyak kategori permintaan didahulukan. Skor kecocokan yang disimpan di penugasan\_relawan dan tampil di layar dihitung sebagai berikut:

```latex
\text{cocok} = 100 \cdot \left(0{,}5 \cdot \frac{\text{kategori dikuasai}}{\text{kategori diminta}} + 0{,}5 \cdot \left(1 - \frac{\text{jarak}}{\text{radius}}\right)\right)
```

**Penugasan:** dikirim ke satu relawan teratas. Relawan punya 5 menit untuk merespons *(usulan, agar KK-07 ≤ 15 menit tercapai dalam tiga percobaan)*. Tolak atau tidak merespons berarti pindah ke relawan berikutnya. Jika kandidat habis, admin mendapat notifikasi untuk menghubungi relawan secara langsung, dan sistem mencoba rekomendasi lagi tiap 5 menit.

### Kode permintaan

Format FS-YYMM-NNNN: tahun dan bulan pengiriman, lalu nomor urut 4 digit yang mulai dari 0001 setiap bulan. Contoh: FS-2611-0042 = permintaan ke-42 pada November 2026. Disimpan di kolom kode\_permintaan, unik, dan tidak bisa diubah.

### Alur status

Status hanya bisa maju sesuai alur di bawah; perubahan lain ditolak sistem. Setiap perubahan menambah satu baris di riwayat\_status. Saat relawan menerima tugas, status\_ketersediaan-nya menjadi Bertugas, dan kembali Tersedia saat permintaan Selesai.

&#91;embedded content: alur status permintaan · 4 status, tanpa verifikasi admin\]

Tidak ada status Ditolak: admin tidak memverifikasi permintaan. Relawan yang menolak tidak mengubah status permintaan; permintaan tetap berstatus Permintaan Diterima (artinya sudah diterima sistem dan sedang dicarikan relawan) sampai ada relawan yang menerima.

## Data dan integrasi

Modul ini memakai 8 tabel dari skema relasi gabungan FloodSense (Gambar 3.42 dan 3.44 proposal v12). Nama tabel dan kolom harus sama persis dengan skema gabungan agar migration tidak bentrok dengan modul teman. Integrasi keluar-masuk hanya satu: sensor mengirim data ke modul ini.

### Tabel

| Tabel | Kolom penting | Catatan |
| --- | --- | --- |
| users | id, name, email, password, phone, role, region, consented\_at, created\_at, updated\_at | Milik tim; role = warga/relawan/admin; tidak ada kolom alamat |
| profil\_relawan | id\_relawan, id\_user, keahlian, perlengkapan, kecamatan, status\_ketersediaan, latitude\_terkini, longitude\_terkini | Satu baris per akun relawan; kecamatan = kolom usulan tambahan |
| permintaan\_bantuan | id\_bantuan, id\_user, id\_sensor, kode\_permintaan, jumlah\_orang, kondisi\_rentan, kategori\_bantuan, deskripsi, latitude, longitude, kecamatan, kelurahan, ketinggian\_air, skor\_prioritas, tingkat\_prioritas, status\_bantuan, dibuat\_pada | id\_sensor, kode\_permintaan, kondisi\_rentan, deskripsi, kecamatan, kelurahan, ketinggian\_air = kolom usulan tambahan |
| penugasan\_relawan | id\_penugasan, id\_bantuan, id\_user, jarak\_km, skor\_kecocokan, status\_penugasan, waktu\_ditugaskan, waktu\_respon, waktu\_selesai | Satu baris per percobaan penugasan; id\_user = relawan |
| riwayat\_status | id\_riwayat, id\_bantuan, id\_user, status, catatan, dibuat\_pada | Tabel usulan baru; ditulis setiap status berubah |
| notifikasi | id\_notifikasi, id\_user, pesan, sudah\_dibaca, dibuat\_pada | Tabel usulan baru; notifikasi di dalam aplikasi |
| sensor | id\_sensor, nama\_lokasi, latitude, longitude, status\_perangkat, batas\_ambang, api\_token | Milik modul sensor; api\_token = kolom usulan tambahan, disimpan dalam bentuk hash |
| riwayat\_sensor | id\_riwayat\_sensor, id\_sensor, ketinggian\_air, waktu\_catat | Milik modul sensor; dipakai untuk C4 |

Tipe data mengikuti skema gabungan: INT untuk id (kecuali users.id dan semua foreign key id\_user yang BIGINT), DECIMAL(10,8)/DECIMAL(11,8) untuk koordinat, VARCHAR(20) untuk role, tingkat prioritas, dan status (nilainya divalidasi di API), TIMESTAMP untuk waktu. Lokasi permintaan divalidasi dengan batas koordinat Kota Bandung (lintang -7.05 s.d. -6.82, bujur 107.50 s.d. 107.76); kecamatan dan kelurahan disimpan sebagai teks bebas.

### Kontrak API sensor (masuk)

`POST /api/sensor/readings` dengan header `Authorization: Bearer <api_token sensor>`.

```json
{ "id_sensor": 3, "ketinggian_air": 85.0, "waktu_catat": "2026-12-10T07:30:00+07:00" }
```

| Kode | Arti |
| --- | --- |
| 201 | Data tersimpan |
| 401 | Token salah atau tidak dikirim |
| 422 | Sensor tidak dikenal, nilai di luar 0–500 cm, atau waktu tidak valid |

Interval kirim sensor perlu dikonfirmasi tim (dipakai untuk KK-08); simulator memakai 5 menit.

### Endpoint REST API untuk aplikasi Flutter

Semua *endpoint* di bawah memakai prefix `/api`, format JSON, dan token Laravel Sanctum, kecuali lacak (publik) dan sensor (token sensor).

| Metode | Rute | Peran | Fungsi |
| --- | --- | --- | --- |
| POST | /permintaan | Warga | Kirim permintaan; balikan kode, skor, level |
| GET | /permintaan/saya | Warga | Daftar permintaan sendiri |
| GET | /permintaan/{kode} | Warga | Detail dan linimasa permintaan sendiri |
| GET | /lacak/{kode} | Tamu | Lacak publik tanpa data pribadi |
| GET, PUT | /relawan/profil | Relawan | Lihat dan lengkapi profil |
| PATCH | /relawan/ketersediaan | Relawan | Nyalakan atau matikan status tersedia + kirim lokasi |
| GET | /penugasan | Relawan | Tugas baru dan tugas aktif |
| POST | /penugasan/{id}/terima, /penugasan/{id}/tolak | Relawan | Respons penugasan |
| POST | /penugasan/{id}/status | Relawan | Ubah ke Dalam Perjalanan atau Selesai |
| GET | /peta/permintaan | Relawan, Admin | Penanda permintaan aktif + titik sensor |
| GET | /notifikasi, POST /notifikasi/{id}/baca | Semua | Daftar dan tandai dibaca |
| GET | /admin/dashboard | Admin | Ringkasan per status dan level |
| GET | /admin/permintaan, /admin/permintaan/{id} | Admin | Daftar dan detail permintaan + rekomendasi |
| GET, POST, PATCH | /admin/relawan | Admin | Kelola relawan |
| POST | /admin/sensor/{id}/manual | Admin | Input ketinggian air manual (demo) |
| GET | /admin/rekap | Admin | Unduh CSV |
| POST | /sensor/readings | Sensor | Terima data ketinggian air |

## Kebutuhan non-fungsional

Target mengikuti Tabel 3.2 dan 3.3 proposal; yang ditandai *usulan* adalah tambahan untuk modul ini.

| Aspek | Kebutuhan | Cara cek |
| --- | --- | --- |
| Tampilan | Aplikasi Android dengan tampilan sederhana, jelas di layar 360 dp, tombol utama minimal 48 dp, bahasa sederhana | Uji di ponsel Android |
| Kinerja | Layar peta termuat ≤ 3 detik di jaringan seluler (KK-10); simpan permintaan dan hitung skor ≤ 2 detik *(usulan)* | Flutter DevTools, log waktu respons API |
| Keamanan | Kata sandi di-hash (bawaan Laravel), token Sanctum per pengguna, token API sensor, validasi semua input, HTTPS saat rilis | Uji *black box* input salah |
| Privasi | No. HP dan lokasi lengkap warga hanya terlihat oleh admin dan relawan yang menerima tugas; lacak publik tanpa data pribadi | Uji hak akses per peran |
| Keandalan | Permintaan tetap tersimpan walaupun data sensor tidak ada (C4 = 0) | Uji dengan sensor simulasi dimatikan |
| Kompatibilitas | Android 8.0 (API 26) atau lebih baru | Uji di emulator dan ponsel |
| Biaya | Hanya perangkat lunak sumber terbuka dan peta OpenStreetMap (flutter\_map) | – |
| Keterpeliharaan | Struktur MVC di Laravel, logika SAW dan pencocokan di kelas service terpisah agar bisa diuji (KK-02, KK-04) | *Code review* lewat *pull request* |

## Rencana rilis

Backend dikerjakan dan dites lewat Postman dulu, baru layar Flutter. Satu *pull request* per fitur; tanggal tiap sprint mengikuti jadwal tim.

- **Sprint 0 — Persiapan:** sepakati skema gabungan versi terbaru dan keputusan terbuka di bawah, cek login API (Sanctum) dan *middleware* peran di repo, buat branch modul.
- **Sprint 1 — Data dan permintaan (API):** migration + seeder tabel modul (data asli kecamatan/kelurahan), F7 profil relawan, F8 API sensor + simulator + input manual, F1–F4 permintaan dan skor SAW.
  - Selesai jika: permintaan lewat Postman tersimpan dengan kode dan skor; KK-02 lolos dengan dua contoh di Aturan bisnis.
- **Sprint 2 — Rekomendasi dan status (API):** F5 rekomendasi + *scheduler* 5 menit, terima/tolak, F6 status, lacak, riwayat, F9 notifikasi, F10 dashboard dan kelola relawan.
  - Selesai jika: KK-04 dan KK-09 lolos lewat Postman.
- **Sprint 3 — Layar Flutter:** layar warga (formulir + peta), relawan (beranda, penugasan, tugas aktif), admin (dashboard, peta, kelola relawan).
  - Selesai jika: alur penuh berjalan di ponsel; KK-01 dan KK-10 lolos.
- **Pengujian dan rilis:** *black box* manual (Tabel 3.10), UAT bersama teman sebagai warga, relawan, dan admin (Tabel 3.11, KK-11), kalibrasi bobot SAW dengan relawan atau BPBD (KK-03), *build* APK dan deploy API dengan HTTPS.

Jika waktu sempit, F1–F5 dan F8 didahulukan; F9 dan F10 bisa disederhanakan.

## Keputusan terbuka dan risiko

Keputusan berikut perlu disepakati sebelum Sprint 1; yang pertama paling mendesak karena menyangkut keamanan data warga.

1. **Registrasi admin.** Saat ini siapa pun bisa mendaftar sebagai admin, padahal proposal menyebut akun admin disiapkan pengelola sistem. Usulan: hapus pilihan admin di layar daftar dan buat akun admin lewat seeder.
2. **Kolom tambahan skema gabungan:** riwayat\_status, notifikasi, kolom tambahan di permintaan\_bantuan, penugasan\_relawan, profil\_relawan, dan api\_token di sensor perlu disetujui pemilik tabel.
3. **Angka usulan di Aturan bisnis:** radius 5/10 km, batas respons relawan 5 menit, ulang rekomendasi dan skor tiap 5 menit, radius sensor 3 km.
4. **Format kategori\_bantuan dan keahlian:** usulan disimpan sebagai daftar nama kategori dipisah koma, memakai 5 nama kategori yang sama.
5. **Interval kirim sensor dan cara membagikan api\_token** — disepakati saat sensor fisik tersedia.
6. **Label keahlian di desain** (Logistik, Medis) diganti dengan 5 kategori kebutuhan; desain Figma juga perlu dibersihkan dari elemen verifikasi dan risiko ML.
7. **Notifikasi:** cukup *polling* di dalam aplikasi (gratis) atau memakai push notification FCM.
8. **Pembatalan oleh warga:** apakah warga boleh membatalkan permintaan sebelum ada relawan yang menerima.

| Risiko | Dampak | Penanganan |
| --- | --- | --- |
| Sensor fisik belum ada | C4 dan KK-08 hanya bisa diuji dengan data simulasi | Seeder sensor simulasi, simulator, dan input manual; sebutkan di batasan masalah dan bab pengujian |
| Relawan sedikit saat uji | Rekomendasi sering kosong | Siapkan minimal 10 akun relawan contoh di beberapa kecamatan |
| Tanpa verifikasi admin, ada permintaan palsu | Relawan berangkat sia-sia | Wajib login, satu permintaan aktif per warga, admin bisa menonaktifkan akun penyalahguna |
| GPS ditolak di ponsel | Lokasi tidak akurat | Pin bisa digeser manual; alamat ditampilkan untuk dicek warga |
| Perubahan di repo tim bentrok | Fitur rusak setelah merge | Satu fitur per pull request, jangan ubah migration milik teman |
