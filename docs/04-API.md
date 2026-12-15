# Spesifikasi API — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Kontrak REST API antara aplikasi Flutter dan backend Laravel. Setiap endpoint di sini harus bisa dites lewat Postman sebelum layar Flutter-nya dikerjakan.

## Aturan umum

Semua endpoint memakai prefix `/api`, JSON, dan header `Authorization: Bearer <token>` dari login, kecuali lacak publik dan sensor. Login dan registrasi dibuat teman satu tim; modul ini hanya memakai tokennya.

**Format respons sukses**

```json
{ "success": true, "message": "Permintaan terkirim", "data": { } }
```

**Format respons gagal**

```json
{ "success": false, "message": "Data tidak valid", "errors": { "jumlah_orang": ["Jumlah orang minimal 1."] } }
```

| Kode | Arti | Contoh |
| --- | --- | --- |
| 200 | Berhasil | Ambil data, ubah status |
| 201 | Data baru dibuat | Kirim permintaan, data sensor |
| 401 | Token tidak ada atau salah | Belum login |
| 403 | Peran tidak boleh | Warga membuka endpoint admin |
| 404 | Data tidak ada | Kode permintaan salah |
| 409 | Konflik aturan | Warga masih punya permintaan aktif, penugasan sudah kedaluwarsa |
| 422 | Validasi gagal atau status tidak boleh berubah | Jumlah orang 0, lompat status |
| 500 | Error server | Bug |

Waktu dikirim dalam ISO 8601 zona +07:00, angka desimal sebagai number, dan daftar memakai paginasi `?page=1` dengan 20 data per halaman.

## Endpoint warga dan lacak publik

### POST /permintaan — kirim permintaan (Warga)

| Field | Tipe | Wajib | Aturan |
| --- | --- | --- | --- |
| jumlah\_orang | integer | Ya | ≥ 1 |
| kategori\_bantuan | array string | Ya | ≥ 1, dari: evakuasi, makanan, air\_bersih, obat, penyelamatan |
| kondisi\_rentan | array string | Tidak | dari: lansia, anak, ibu\_hamil, disabilitas, sakit |
| latitude, longitude | number | Ya | Di dalam batas Kota Bandung: lintang -7.05 s.d. -6.82, bujur 107.50 s.d. 107.76 |
| kecamatan | string | Ya | Teks bebas, ≤ 50 karakter |
| kelurahan | string | Tidak | Teks bebas, ≤ 50 karakter |
| deskripsi | string | Tidak | ≤ 500 karakter |

```json
{
  "jumlah_orang": 5,
  "kategori_bantuan": ["evakuasi", "makanan"],
  "kondisi_rentan": ["lansia", "anak"],
  "latitude": -6.95670000, "longitude": 107.69350000,
  "kecamatan": "Gedebage", "kelurahan": "Rancabolang",
  "deskripsi": "Air masuk rumah setinggi pinggang"
}
```

Respons 201:

```json
{ "success": true, "message": "Permintaan terkirim", "data": {
  "kode_permintaan": "FS-2612-0042", "status_bantuan": "Permintaan Diterima",
  "skor_prioritas": 77.0, "tingkat_prioritas": "Darurat",
  "ketinggian_air": 85.0, "sensor": "Cikapundung Viaduct (simulasi)",
  "rincian_skor": { "C1": 9, "C2": 25, "C3": 20, "C4": 20, "C5": 3 } } }
```

409 jika warga masih punya permintaan yang belum Selesai (data berisi kode permintaan aktifnya).

### GET /permintaan/saya — daftar permintaan sendiri (Warga)

Mengembalikan daftar `{kode_permintaan, status_bantuan, tingkat_prioritas, dibuat_pada}` terbaru di atas.

### GET /permintaan/{kode} — detail milik sendiri (Warga)

Semua kolom permintaan + `riwayat` (status, waktu, catatan) + `relawan` (name, phone, perkiraan\_tiba\_menit) bila sudah ada yang menerima. 404 jika kode bukan milik warga tersebut.

### GET /lacak/{kode} — lacak publik (tanpa login)

```json
{ "success": true, "data": {
  "kode_permintaan": "FS-2612-0042", "status_bantuan": "Dalam Perjalanan",
  "tingkat_prioritas": "Darurat",
  "riwayat": [ { "status": "Permintaan Diterima", "waktu": "2026-12-10T07:30:00+07:00" },
               { "status": "Relawan Ditemukan", "waktu": "2026-12-10T07:34:00+07:00" },
               { "status": "Dalam Perjalanan", "waktu": "2026-12-10T07:36:00+07:00" } ],
  "relawan": { "nama_depan": "Arkan", "perkiraan_tiba_menit": 12 } } }
```

Tidak memuat nama warga, nomor HP, alamat, atau koordinat. Dibatasi 30 request per menit per IP agar kode tidak ditebak.

## Endpoint relawan

Semua endpoint di bagian ini memerlukan peran relawan.

| Metode dan rute | Fungsi | Body | Respons penting |
| --- | --- | --- | --- |
| GET /relawan/profil | Ambil profil | – | keahlian, perlengkapan, kecamatan, status\_ketersediaan, `lengkap` (boolean) |
| PUT /relawan/profil | Lengkapi profil | keahlian\[\] (≥ 1), perlengkapan, kecamatan | Profil tersimpan |
| PATCH /relawan/ketersediaan | Nyalakan/matikan Tersedia | tersedia (boolean), latitude, longitude | status\_ketersediaan baru; 409 jika sedang Bertugas dan ingin mematikan |
| GET /penugasan | Tugas baru + tugas aktif | – | `baru`: penugasan Menunggu Respons; `aktif`: penugasan Diterima |
| GET /penugasan/{id} | Detail penugasan | – | Permintaan (skor, level, kebutuhan, jumlah orang, kondisi, air, jarak, sisa waktu respons); nomor HP warga hanya jika sudah Diterima |
| POST /penugasan/{id}/terima | Ambil tugas | – | Penugasan Diterima, permintaan Relawan Ditemukan, relawan Bertugas; 409 jika sudah kedaluwarsa |
| POST /penugasan/{id}/tolak | Tolak tugas | alasan (opsional) | Penugasan Ditolak, sistem langsung mencari relawan berikutnya |
| POST /penugasan/{id}/status | Majukan status | status: Dalam Perjalanan atau Selesai, catatan (opsional) | Status baru + riwayat; 422 jika melompat; saat Selesai relawan kembali Tersedia |

Contoh respons `GET /penugasan/{id}` sebelum diterima:

```json
{ "success": true, "data": {
  "id_penugasan": 31, "status_penugasan": "Menunggu Respons", "sisa_detik": 212,
  "jarak_km": 1.8, "perkiraan_tempuh_menit": 6, "skor_kecocokan": 82.0,
  "permintaan": { "kode_permintaan": "FS-2612-0042", "tingkat_prioritas": "Darurat",
    "skor_prioritas": 77.0, "kategori_bantuan": ["evakuasi", "makanan"],
    "jumlah_orang": 5, "kondisi_rentan": ["lansia", "anak"], "ketinggian_air": 85.0,
    "kecamatan": "Gedebage", "latitude": -6.9567, "longitude": 107.6935 } } }
```

Perkiraan tempuh dihitung kasar dari jarak dengan kecepatan 20 km/jam *(usulan)*; rute sebenarnya dibuka di Google Maps dari tombol di aplikasi.

## Endpoint admin, peta, dan notifikasi

| Metode dan rute | Peran | Fungsi | Parameter / body | Respons penting |
| --- | --- | --- | --- | --- |
| GET /peta/permintaan | Relawan, Admin | Penanda peta | ?tingkat=Darurat | permintaan aktif (kode, lat, lng, level, kebutuhan utama, status) + sensor (nama, lat, lng, ketinggian\_air terbaru) |
| GET /notifikasi | Semua | Daftar notifikasi | ?belum\_dibaca=1 | daftar + `jumlah_belum_dibaca` |
| POST /notifikasi/{id}/baca | Semua | Tandai dibaca | – | sudah\_dibaca true |
| GET /admin/dashboard | Admin | Ringkasan | ?tanggal=2026-12-10 | jumlah per status hari ini, jumlah aktif per level, `tanpa_relawan` (daftar kode yang > 10 menit belum dapat relawan) |
| GET /admin/permintaan | Admin | Daftar permintaan | ?status=&tingkat=&cari=&page= | urut skor tertinggi |
| GET /admin/permintaan/{id} | Admin | Detail | – | semua kolom + rincian skor + daftar penugasan (relawan, jarak, skor\_kecocokan, status\_penugasan) + data kontak warga |
| GET /admin/relawan | Admin | Daftar relawan | ?status=&kecamatan= | profil + jumlah tugas selesai |
| POST /admin/relawan | Admin | Tambah relawan | name, email, phone, password, keahlian\[\], kecamatan | akun + profil dibuat |
| PATCH /admin/relawan/{id} | Admin | Ubah / nonaktifkan | keahlian\[\], kecamatan, status\_ketersediaan | profil baru |
| POST /admin/sensor/{id}/manual | Admin | Input air manual (demo) | ketinggian\_air | baris riwayat\_sensor baru |
| GET /admin/rekap | Admin | Unduh CSV | ?dari=&sampai= | file CSV (kode, waktu, kecamatan, level, status, relawan, waktu selesai) |

Batas "> 10 menit belum dapat relawan" untuk peringatan dashboard adalah usulan dan diambil dari `config/floodsense.php`.

## Endpoint sensor

### POST /sensor/readings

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
