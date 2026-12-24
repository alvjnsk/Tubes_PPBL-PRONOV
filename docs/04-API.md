# Spesifikasi API — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L · diperbarui 17 Desember 2026 sesuai kode

Kontrak REST API antara aplikasi Flutter dan backend Laravel. Bagian di atas "Rencana (belum dibuat)" menggambarkan perilaku kode di `floodsense_api` saat ini.

## Aturan umum

Semua endpoint memakai prefix `/api`, JSON, dan header `Authorization: Bearer <token>` dari login. Login dan registrasi dibuat teman satu tim; modul ini hanya memakai tokennya (berlaku 12 jam).

Waktu dikirim dalam ISO 8601 zona +07:00. Angka desimal dikirim sebagai number (nilai bulat tampil tanpa `.0`). Hanya antrean verifikasi yang memakai paginasi.

**Format respons sukses**

```json
{ "success": true, "message": "Permintaan terkirim", "data": { } }
```

**Format respons gagal**

```json
{ "success": false, "message": "Data tidak valid", "errors": { "jumlah_orang": ["Jumlah orang minimal 1."] } }
```

`errors` hanya ada pada 422 validasi. Sebagian 409 dan 422 membawa `data`.

| Kode | Arti |
| --- | --- |
| 200 | Berhasil |
| 201 | Permintaan baru dibuat |
| 401 | Token tidak ada, salah, atau kedaluwarsa |
| 403 | Peran tidak boleh, atau penugasan milik relawan lain |
| 404 | Data tidak ada |
| 409 | Konflik aturan (permintaan masih aktif, status penugasan tidak sesuai, relawan sedang Bertugas) |
| 422 | Validasi gagal, atau admin memproses permintaan yang bukan Menunggu Verifikasi |

**401** (semua endpoint modul ini):

```json
{ "success": false, "message": "Sesi berakhir. Silakan masuk lagi." }
```

**403** peran salah (semua endpoint modul ini):

```json
{ "success": false, "message": "Akses tidak diizinkan." }
```

401 dan 403 peran berlaku untuk setiap endpoint di bawah, jadi tidak diulang. `{id}` harus angka; selain angka menghasilkan 404 bawaan Laravel.

## Daftar endpoint

| Metode dan rute | Peran | Fungsi |
| --- | --- | --- |
| POST /permintaan | Warga | Kirim permintaan |
| GET /permintaan/saya | Warga | Permintaan terbaru milik sendiri |
| GET /permintaan/antrean | Admin | Antrean verifikasi |
| POST /permintaan/{id}/verifikasi | Admin | Verifikasi permintaan |
| POST /permintaan/{id}/tolak | Admin | Tolak permintaan |
| GET /penugasan | Relawan | Tawaran dan tugas aktif |
| POST /penugasan/{id}/terima | Relawan | Terima tawaran |
| POST /penugasan/{id}/tolak | Relawan | Tolak tawaran |
| POST /penugasan/{id}/berangkat | Relawan | Mulai perjalanan |
| POST /penugasan/{id}/selesai | Relawan | Selesaikan tugas |
| GET /relawan/ketersediaan | Relawan | Status dan lokasi |
| PUT /relawan/ketersediaan | Relawan | Ubah status dan lokasi |
| GET /relawan/profil | Relawan | Ambil profil |
| PUT /relawan/profil | Relawan | Simpan keahlian dan kecamatan |

## Permintaan bantuan

Status permintaan: `Menunggu Verifikasi` → `Permintaan Diterima` → `Relawan Ditemukan` → `Dalam Perjalanan` → `Selesai`. Dari `Menunggu Verifikasi`, admin juga bisa menjadikannya `Ditolak`.

### POST /permintaan (Warga)

| Field | Tipe | Wajib | Aturan |
| --- | --- | --- | --- |
| jumlah\_orang | integer | Ya | 1 s.d. 1000 |
| kategori\_bantuan | array string | Ya | ≥ 1, tidak berulang, dari: evakuasi, makanan, air\_bersih, obat, penyelamatan |
| kondisi\_rentan | array string | Tidak | tidak berulang, dari: lansia, anak, ibu\_hamil, disabilitas, sakit |
| latitude, longitude | number | Ya | Lintang -7.05 s.d. -6.82, bujur 107.50 s.d. 107.76 |
| kecamatan | string | Ya | ≤ 50 karakter |
| kelurahan | string | Tidak | ≤ 50 karakter |
| deskripsi | string | Tidak | ≤ 500 karakter |

```json
{ "jumlah_orang": 5, "kategori_bantuan": ["evakuasi", "makanan"], "kondisi_rentan": ["lansia", "anak"],
  "latitude": -6.9567, "longitude": 107.6935, "kecamatan": "Gedebage", "kelurahan": "Rancabolang",
  "deskripsi": "Air masuk rumah setinggi pinggang" }
```

Respons 201:

```json
{ "success": true, "message": "Permintaan terkirim", "data": {
  "kode_permintaan": "FS-2612-0042", "status_bantuan": "Menunggu Verifikasi",
  "skor_prioritas": 77, "tingkat_prioritas": "Darurat",
  "ketinggian_air": 85, "sensor": "Cikapundung Viaduct (simulasi)",
  "rincian_skor": { "C1": 9, "C2": 25, "C3": 20, "C4": 20, "C5": 3 } } }
```

`sensor` dan `ketinggian_air` bernilai `null` jika tidak ada sensor aktif dalam radius 3 km dengan pembacaan 15 menit terakhir. `tingkat_prioritas`: `Darurat` (skor ≥ 70 atau ada kategori penyelamatan), `Tinggi` (skor ≥ 45), selain itu `Sedang`.

Error:

- **409** warga masih punya permintaan yang belum `Selesai` atau `Ditolak`:

```json
{ "success": false, "message": "Kamu masih punya permintaan aktif.", "data": { "kode_permintaan": "FS-2612-0042" } }
```

- **422** validasi (format umum di atas).

### GET /permintaan/saya (Warga)

Mengembalikan **satu objek**, yaitu permintaan terbaru milik warga, bukan daftar.

```json
{ "success": true, "message": "Permintaan terbaru", "data": {
  "kode_permintaan": "FS-2612-0042", "status_bantuan": "Relawan Ditemukan",
  "tingkat_prioritas": "Darurat", "skor_prioritas": 77, "jumlah_orang": 5,
  "kategori_bantuan": ["evakuasi", "makanan"], "kondisi_rentan": ["lansia", "anak"],
  "kecamatan": "Gedebage", "kelurahan": "Rancabolang", "ketinggian_air": 85,
  "dibuat_pada": "2026-12-10T07:30:00+07:00",
  "riwayat": [
    { "status": "Menunggu Verifikasi", "catatan": null, "waktu": "2026-12-10T07:30:00+07:00" },
    { "status": "Permintaan Diterima", "catatan": null, "waktu": "2026-12-10T07:32:00+07:00" },
    { "status": "Relawan Ditemukan", "catatan": null, "waktu": "2026-12-10T07:34:00+07:00" } ],
  "relawan": { "nama": "Arkan Pratama", "jarak_km": 2 } } }
```

`relawan` bernilai `null` sampai ada relawan yang menerima. Nomor HP dan email relawan tidak dikirim. Alasan penolakan admin, jika diisi, muncul di `riwayat[].catatan`.

Jika warga belum pernah membuat permintaan (tetap 200):

```json
{ "success": true, "message": "Belum ada permintaan", "data": null }
```

### GET /permintaan/antrean (Admin)

Permintaan berstatus `Menunggu Verifikasi`, 20 per halaman (`?page=1`). Urutan: skor tertinggi, lalu yang paling lama menunggu.

```json
{ "success": true, "message": "Antrean verifikasi",
  "data": [ {
    "id_bantuan": 4, "kode_permintaan": "FS-2612-0042", "status_bantuan": "Menunggu Verifikasi",
    "skor_prioritas": 77, "tingkat_prioritas": "Darurat", "jumlah_orang": 5,
    "kategori_bantuan": ["evakuasi", "makanan"], "kondisi_rentan": ["lansia", "anak"],
    "deskripsi": "Air masuk rumah setinggi pinggang", "latitude": -6.9567, "longitude": 107.6935,
    "kecamatan": "Gedebage", "kelurahan": "Rancabolang", "ketinggian_air": 85,
    "dibuat_pada": "2026-12-10T07:30:00+07:00",
    "warga": { "name": "Warga Uji", "phone": "+6281200000000" } } ],
  "meta": { "page": 1, "per_page": 20, "total": 1, "last_page": 1 } }
```

### POST /permintaan/{id}/verifikasi (Admin)

Tanpa body. `{id}` adalah `id_bantuan`. Status menjadi `Permintaan Diterima`, lalu sistem langsung mencari relawan. Jika pencarian gagal, verifikasi tetap berhasil.

```json
{ "success": true, "message": "Permintaan diverifikasi",
  "data": { "kode_permintaan": "FS-2612-0042", "status_bantuan": "Permintaan Diterima" } }
```

Error:

- **404** `{ "success": false, "message": "Permintaan tidak ditemukan." }`
- **422** status bukan `Menunggu Verifikasi`:

```json
{ "success": false, "message": "Permintaan FS-2612-0042 berstatus Permintaan Diterima, bukan Menunggu Verifikasi.",
  "data": { "kode_permintaan": "FS-2612-0042", "status_bantuan": "Permintaan Diterima" } }
```

### POST /permintaan/{id}/tolak (Admin)

| Field | Tipe | Wajib | Aturan |
| --- | --- | --- | --- |
| alasan | string | Tidak | boleh kosong atau `null`, ≤ 500 karakter |

Aturan ini ditulis langsung di `PermintaanController::tolak` (tidak memakai FormRequest).

```json
{ "success": true, "message": "Permintaan ditolak",
  "data": { "kode_permintaan": "FS-2612-0042", "status_bantuan": "Ditolak" } }
```

Error: **404** dan **422** status seperti verifikasi, serta **422** validasi:

```json
{ "success": false, "message": "Data tidak valid", "errors": { "alasan": ["Alasan maksimal 500 karakter."] } }
```

## Penugasan relawan

Status penugasan: `Menunggu Respons`, `Diterima`, `Ditolak`, `Kedaluwarsa`, `Selesai`.

### GET /penugasan (Relawan)

Satu daftar berisi penugasan milik sendiri berstatus `Menunggu Respons` (di atas) dan `Diterima`. Daftar kosong: `"data": []`.

```json
{ "success": true, "message": "Daftar penugasan", "data": [ {
  "id_penugasan": 31, "status_penugasan": "Menunggu Respons",
  "jarak_km": 1.8, "skor_kecocokan": 82, "waktu_ditugaskan": "2026-12-10T07:32:00+07:00",
  "permintaan": {
    "kode_permintaan": "FS-2612-0042", "status_bantuan": "Permintaan Diterima",
    "tingkat_prioritas": "Darurat", "skor_prioritas": 77,
    "kategori_bantuan": ["evakuasi", "makanan"], "jumlah_orang": 5,
    "kondisi_rentan": ["lansia", "anak"], "ketinggian_air": 85,
    "kecamatan": "Gedebage", "kelurahan": "Rancabolang",
    "latitude": -6.9567, "longitude": 107.6935 } } ] }
```

Nama dan nomor HP warga tidak dikirim.

### Aksi penugasan (Relawan)

Keempatnya `POST` tanpa body.

| Rute | Syarat | Akibat | `message` sukses |
| --- | --- | --- | --- |
| /penugasan/{id}/terima | penugasan `Menunggu Respons`, permintaan `Permintaan Diterima` | penugasan `Diterima`, permintaan `Relawan Ditemukan`, relawan `Bertugas` | Penugasan diterima |
| /penugasan/{id}/tolak | penugasan `Menunggu Respons` | penugasan `Ditolak`, status permintaan tetap, relawan berikutnya langsung dicari | Penugasan ditolak |
| /penugasan/{id}/berangkat | penugasan `Diterima`, permintaan `Relawan Ditemukan` | permintaan `Dalam Perjalanan` | Status: dalam perjalanan |
| /penugasan/{id}/selesai | penugasan `Diterima`, permintaan `Dalam Perjalanan` | penugasan `Selesai`, permintaan `Selesai`, relawan `Tersedia` | Penugasan selesai |

Respons 200 (contoh terima):

```json
{ "success": true, "message": "Penugasan diterima", "data": {
  "id_penugasan": 31, "status_penugasan": "Diterima",
  "kode_permintaan": "FS-2612-0042", "status_bantuan": "Relawan Ditemukan" } }
```

Error:

- **403** `{ "success": false, "message": "Penugasan ini bukan milik kamu." }`
- **404** `{ "success": false, "message": "Penugasan tidak ditemukan." }`
- **409** status tidak memenuhi syarat:

```json
{ "success": false,
  "message": "Aksi ini hanya bisa untuk penugasan Menunggu Respons dengan permintaan Permintaan Diterima. Sekarang penugasan Kedaluwarsa, permintaan Permintaan Diterima.",
  "data": { "status_penugasan": "Kedaluwarsa", "status_bantuan": "Permintaan Diterima" } }
```

Tawaran baru berubah menjadi `Kedaluwarsa` saat scheduler berjalan. Selama scheduler belum memprosesnya, tawaran yang sudah lewat batas waktu masih bisa diterima.

## Ketersediaan relawan

### GET /relawan/ketersediaan (Relawan)

```json
{ "success": true, "message": "Ketersediaan relawan", "data": {
  "status_ketersediaan": "Tersedia", "latitude_terkini": -6.9387, "longitude_terkini": 107.6935 } }
```

Relawan tanpa profil mendapat `Tidak Tersedia` dengan lokasi `null`.

### PUT /relawan/ketersediaan (Relawan)

| Field | Tipe | Wajib | Aturan |
| --- | --- | --- | --- |
| status\_ketersediaan | string | Ya | `Tersedia` atau `Tidak Tersedia` (`Bertugas` hanya diatur sistem) |
| latitude\_terkini | number | Jika Tersedia | -7.05 s.d. -6.82 |
| longitude\_terkini | number | Jika Tersedia | 107.50 s.d. 107.76 |

Lokasi hanya disimpan jika lintang dan bujur dikirim keduanya. Profil dibuat otomatis jika belum ada.

```json
{ "status_ketersediaan": "Tersedia", "latitude_terkini": -6.9387, "longitude_terkini": 107.6935 }
```

Respons 200 sama seperti GET, dengan `message` "Ketersediaan diperbarui".

Error:

- **409** relawan sedang `Bertugas`: `{ "success": false, "message": "Kamu sedang bertugas. Selesaikan tugas dulu sebelum mengubah ketersediaan." }`
- **422** validasi, contoh: `{ "success": false, "message": "Data tidak valid", "errors": { "latitude_terkini": ["Lokasi di luar Kota Bandung."] } }`

## Profil relawan

### GET /relawan/profil (Relawan)

```json
{ "success": true, "message": "Profil relawan", "data": {
  "keahlian": ["makanan", "air_bersih"], "kecamatan": "Buahbatu",
  "status_ketersediaan": "Tersedia", "latitude": -6.948, "longitude": 107.653,
  "profil_lengkap": true } }
```

`profil_lengkap` bernilai `true` jika keahlian dan kecamatan terisi (lokasi tidak dihitung). Penanda ini hanya untuk mengingatkan relawan di aplikasi; relawan dengan profil belum lengkap tetap bisa ditawari tugas (lihat "Pencocokan relawan"). Relawan tanpa profil mendapat `keahlian: []`, `kecamatan: null`, `profil_lengkap: false`.

### PUT /relawan/profil (Relawan)

| Field | Tipe | Wajib | Aturan |
| --- | --- | --- | --- |
| keahlian | array string | Ya | ≥ 1, tidak berulang, dari: evakuasi, makanan, air\_bersih, obat, penyelamatan |
| kecamatan | string | Ya | ≤ 50 karakter |

```json
{ "keahlian": ["makanan"], "kecamatan": "Sumur Bandung" }
```

Respons 200 sama seperti GET, dengan `message` "Profil disimpan". Status dan lokasi tidak berubah. Boleh dipanggil saat `Bertugas`.

Error: **422** validasi, contoh: `{ "success": false, "message": "Data tidak valid", "errors": { "keahlian": ["Pilih minimal satu keahlian."] } }`

## Status ketersediaan otomatis

- Menerima tugas → relawan menjadi `Bertugas`. Selama itu status dan lokasi tidak bisa diubah (409).
- Menyelesaikan tugas → relawan kembali `Tersedia`.
- Menolak tawaran atau membiarkannya kedaluwarsa tidak mengubah status relawan.
- Di aplikasi tidak ada sakelar ketersediaan. Tombol "Simpan lokasi" mengirim `PUT /relawan/ketersediaan` dengan `status_ketersediaan: "Tersedia"`. API masih menerima `Tidak Tersedia`.

## Pencocokan relawan

Dijalankan setelah verifikasi admin, setelah relawan menolak, dan oleh scheduler tiap 5 menit untuk permintaan `Permintaan Diterima` yang tidak punya penugasan aktif. Pencocokan menolak membuat tawaran untuk permintaan yang statusnya bukan `Permintaan Diterima` (misalnya `Menunggu Verifikasi`).

**Syarat kandidat** (semuanya wajib):

- status `Tersedia`;
- lokasi terkini (lintang dan bujur) terisi;
- tidak punya penugasan `Menunggu Respons` atau `Diterima`;
- belum pernah ditawari permintaan yang sama.

Keahlian dan kecamatan **bukan syarat**. Kecamatan tidak dipakai dalam pencocokan; jarak dihitung dari koordinat.

**Keahlian adalah prioritas.** Kebutuhan utama permintaan adalah kategori bernilai tertinggi (penyelamatan > evakuasi > obat > air\_bersih > makanan). Tingkat dicoba berurutan dan pencarian berhenti di tingkat pertama yang ada kandidatnya:

| Tingkat | Kandidat | Jarak maksimum |
| --- | --- | --- |
| 1 | keahlian memuat kebutuhan utama | 5 km |
| 2 | keahlian memuat kebutuhan utama | 10 km |
| 3 | relawan mana pun (keahlian cocok atau tidak, termasuk kosong) | 5 km |
| 4 | relawan mana pun | 10 km |

Jadi relawan yang cocok di 7 km didahulukan daripada relawan tanpa keahlian di 1 km. Relawan yang cocok di dalam 10 km tidak pernah kalah dari yang tidak cocok.

Jarak dihitung dengan rumus Haversine (garis lurus). Di dalam satu tingkat, urutannya berdasarkan skor kecocokan = 100 × (0,5 × kategori dikuasai / kategori diminta + 0,5 × (1 − jarak / radius tingkat itu)). Hanya satu relawan terbaik yang ditawari pada satu waktu (seri: jarak terdekat, lalu id terkecil). Di tingkat 3 dan 4 kategori yang dikuasai tetap menambah skor, jadi relawan yang menguasai kategori tambahan bisa mengalahkan yang sedikit lebih dekat.

Tawaran berlaku `FS_TAWARAN_BATAS_MENIT` menit (bawaan 5). Radius diatur dengan `FS_MATCHING_RADIUS_KM` dan `FS_MATCHING_RADIUS_MAKS_KM`. Scheduler dijalankan dengan `php artisan schedule:work`.

## Rencana (belum dibuat)

Endpoint di bagian ini **belum ada** di `routes/api.php`. Isinya rancangan awal dan bisa berubah.

| Metode dan rute | Peran | Fungsi |
| --- | --- | --- |
| GET /permintaan/{kode} | Warga | Detail permintaan milik sendiri |
| GET /lacak/{kode} | Publik | Lacak status tanpa login |
| GET /peta/permintaan | Relawan, Admin | Penanda peta permintaan aktif dan sensor |
| GET /notifikasi | Semua | Daftar notifikasi |
| POST /notifikasi/{id}/baca | Semua | Tandai dibaca |
| GET /admin/dashboard | Admin | Ringkasan |
| GET /admin/permintaan, GET /admin/permintaan/{id} | Admin | Daftar dan detail permintaan |
| GET, POST /admin/relawan; PATCH /admin/relawan/{id} | Admin | Kelola relawan |
| POST /admin/sensor/{id}/manual | Admin | Input tinggi air manual |
| GET /admin/rekap | Admin | Unduh CSV |

### Endpoint sensor

#### POST /sensor/readings

Dipanggil oleh sensor fisik, simulator, atau Postman. Header `Authorization: Bearer <api_token sensor>`; token ini berbeda dengan token pengguna.

```json
{ "id_sensor": 3, "ketinggian_air": 85.0, "waktu_catat": "2026-12-10T07:30:00+07:00" }
```

| Kode | Kapan |
| --- | --- |
| 201 | Tersimpan ke riwayat\_sensor |
| 401 | Token salah atau tidak cocok dengan id\_sensor |
| 422 | Sensor tidak dikenal, ketinggian\_air di luar 0–500 cm, atau waktu\_catat lebih dari 10 menit di masa depan |

`waktu_catat` boleh dikosongkan; server memakai waktu saat diterima. Satu sensor maksimal 60 request per menit.
