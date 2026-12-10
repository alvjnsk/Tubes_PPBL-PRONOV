# Spesifikasi Layar & Alur Aplikasi — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Daftar layar Flutter yang dibangun modul ini, isinya, endpoint yang dipanggil, dan perilakunya saat data kosong atau gagal dimuat. Desain visual mengikuti Figma; dokumen ini yang jadi patokan perilakunya.

## Alur navigasi per peran

Semua pengguna mulai dari Splash → Login/Registrasi. Setelah login, aplikasi membuka beranda sesuai peran di token. Layar Lacak juga bisa dibuka dari halaman Login tanpa akun.

| Peran | Tab bawah | Alur utama |
| --- | --- | --- |
| Warga | Beranda · Lacak · Riwayat · Akun | Beranda → Minta Bantuan (Lokasi → Kebutuhan → Jumlah orang → Kondisi) → Permintaan Terkirim → Lacak |
| Relawan | Beranda · Peta · Notifikasi · Profil | (Lengkapi Profil jika belum) → Beranda → Detail Penugasan → Ambil Tugas → Tugas Aktif → Berangkat → Selesai |
| Admin | Dashboard · Permintaan · Peta · Relawan | Dashboard → Daftar Permintaan → Detail Permintaan → (Hubungi Relawan bila belum dapat) |

**Aturan navigasi**

- Token kedaluwarsa di layar mana pun → kembali ke Login.
- Ketuk notifikasi → langsung ke layar terkait (Detail Penugasan untuk relawan, Lacak untuk warga).
- Tombol kembali di formulir Minta Bantuan bertanya dulu sebelum membuang isian.

## Layar warga

Warga hanya punya satu jalur utama: tombol merah di beranda → formulir 4 langkah → layar terkirim → lacak. Semua layar mendukung kondisi memuat, kosong, dan gagal.

| Layar | Isi | Endpoint | Kondisi khusus |
| --- | --- | --- | --- |
| Beranda warga | Tombol besar "Minta Bantuan Darurat"; kartu permintaan aktif jika ada | GET /permintaan/saya | Ada permintaan aktif → tombol berubah jadi "Lihat permintaan saya" |
| Minta Bantuan — 1. Lokasi | Peta flutter\_map + pin, tombol "Pakai lokasi saya", alamat/kelurahan/kecamatan | – (GPS + geocoding) | Izin lokasi ditolak → pin bisa digeser; di luar Kota Bandung → pesan, tombol Lanjut mati |
| 2. Kebutuhan | 5 kartu kategori (bisa pilih lebih dari satu) | – | Belum memilih → tombol Lanjut mati |
| 3. Jumlah orang | Stepper angka, minimal 1 | – |  |
| 4. Kondisi | Centang lansia, anak, ibu hamil, disabilitas, sakit + catatan opsional; tombol Kirim | POST /permintaan | 409 → dialog "Kamu masih punya permintaan aktif" + tombol ke permintaan itu; error jaringan → data formulir tidak hilang, tombol Coba lagi |
| Permintaan Terkirim | Kode besar + tombol salin, level + skor, ketinggian air, status Permintaan Diterima, "Sedang mencarikan relawan terdekat" | data dari respons POST |  |
| Lacak | Kolom kode (terisi otomatis bila dari aplikasi), linimasa 4 status, nama relawan + perkiraan tiba | GET /lacak/{kode}; polling 30 detik | Kode salah → "Kode tidak ditemukan" |
| Riwayat permintaan | Daftar permintaan lama | GET /permintaan/saya | Kosong → "Belum ada permintaan" |

Layar Lacak juga bisa dibuka dari halaman login (tanpa akun) untuk warga yang hanya punya kode.

## Layar relawan

Relawan wajib melengkapi profil sebelum sakelar Tersedia bisa dinyalakan. Penugasan baru tampil paling atas di beranda dengan hitung mundur 5 menit.

| Layar | Isi | Endpoint | Kondisi khusus |
| --- | --- | --- | --- |
| Lengkapi Profil | Pilih keahlian (5 kategori), perlengkapan, kecamatan | GET/PUT /relawan/profil | Muncul otomatis saat profil belum lengkap |
| Beranda relawan | Sakelar "Tersedia menerima tugas", kartu penugasan baru (skor, level, kebutuhan, jarak, hitung mundur), kartu tugas aktif | GET /penugasan, PATCH /relawan/ketersediaan; polling 30 detik | Tidak tersedia → "Nyalakan Tersedia untuk menerima tugas"; tidak ada tugas → "Belum ada penugasan" |
| Detail Penugasan | Skor + rincian, kebutuhan, jumlah orang, kondisi, air, jarak + perkiraan tempuh, peta kecil; tombol Ambil Tugas dan Tolak | GET /penugasan/{id}, POST terima/tolak | Waktu habis → tombol mati + "Penugasan dialihkan ke relawan lain"; Tolak → pilihan alasan opsional |
| Tugas Aktif | Nama dan nomor warga (tombol Telepon/WhatsApp), alamat (hasil geocoding dari koordinat), tombol "Buka di Google Maps", tombol status berikutnya (Berangkat → Selesai) | GET /penugasan/{id}, POST /penugasan/{id}/status | Konfirmasi sebelum Selesai |
| Peta Permintaan | Penanda permintaan berwarna sesuai level + titik sensor | GET /peta/permintaan | Hanya permintaan aktif |

## Layar admin/koordinator

Admin hanya memantau dan mengelola relawan; tidak ada tombol verifikasi atau tolak permintaan.

| Layar | Isi | Endpoint | Kondisi khusus |
| --- | --- | --- | --- |
| Dashboard Bantuan | Jumlah per status hari ini, jumlah aktif per level, kotak peringatan "Belum dapat relawan" berisi kode yang menunggu > 10 menit, tombol Rekap | GET /admin/dashboard | Peringatan kosong → kotak disembunyikan |
| Daftar Permintaan | Kartu urut skor tertinggi, pencarian kode/kelurahan, filter level dan status | GET /admin/permintaan | Kosong → "Tidak ada permintaan aktif" |
| Detail Permintaan | Peta lokasi, kebutuhan, jumlah orang, rincian skor 5 kriteria, riwayat penugasan (relawan, jarak, kecocokan, status), kontak warga, tombol Hubungi Relawan (telepon/WhatsApp relawan sekitar) | GET /admin/permintaan/{id} |  |
| Peta Permintaan | Sama dengan relawan + filter level | GET /peta/permintaan |  |
| Kelola Relawan | Daftar relawan + filter status/kecamatan, tambah, ubah, nonaktifkan | GET/POST/PATCH /admin/relawan | Konfirmasi sebelum menonaktifkan |
| Input Air Manual (demo) | Pilih sensor simulasi, isi ketinggian air | POST /admin/sensor/{id}/manual | Hanya tampil jika mode simulasi aktif |

## Komponen bersama

Komponen ini dibuat sekali di folder `widgets/` dan dipakai di semua layar agar tampilan konsisten.

**Warna level prioritas**

| Level | Warna | Kode hex usulan |
| --- | --- | --- |
| Darurat (skor ≥ 70) | Merah | #D32F2F |
| Tinggi (45–69) | Oranye | #F57C00 |
| Sedang (< 45) | Kuning | #FBC02D |

**Widget status permintaan (4 tahap)**

| Status | Ikon | Warna |
| --- | --- | --- |
| Permintaan Diterima | Kotak masuk | Biru #1976D2 |
| Relawan Ditemukan | Orang | Ungu #7B1FA2 |
| Dalam Perjalanan | Mobil | Oranye #F57C00 |
| Selesai | Centang | Hijau #388E3C |

Tahap yang sudah lewat diberi warna penuh; tahap berikutnya abu-abu.

**Komponen lain**

- `PriorityBadge`: label level + skor.
- `StatusTimeline`: linimasa 4 tahap di atas.
- `CountdownChip`: hitung mundur 5 menit penugasan.
- `EmptyState` dan `ErrorState`: ikon, pesan, tombol Coba lagi.
- `LoadingButton`: tombol yang mati saat mengirim agar tidak dobel kirim.

**Pesan standar**

| Situasi | Pesan |
| --- | --- |
| Tidak ada internet | Koneksi terputus. Periksa internet lalu coba lagi. |
| Sesi habis (401) | Sesi berakhir. Silakan masuk lagi. |
| Server error (500) | Terjadi gangguan. Coba beberapa saat lagi. |
| Validasi gagal (422) | Tampilkan pesan per kolom dari API |
| Berhasil kirim | Permintaan terkirim. Simpan kodenya untuk melacak. |

## Perubahan Figma yang perlu dilakukan

Desain Figma lama (Gambar 3.45–3.51 di proposal) masih memuat hal yang sudah dihapus di v12. Perbaiki dulu sebelum ngoding UI.

| Bagian | Sekarang di Figma | Ubah menjadi |
| --- | --- | --- |
| Nama status pertama | Menunggu Relawan / Menunggu Verifikasi | Permintaan Diterima |
| Label prioritas | "Prediksi ML" / confidence | Skor SAW + level (Darurat/Tinggi/Sedang) |
| Layar admin | Tombol Verifikasi / Tolak permintaan | Hapus; ganti dengan Detail Permintaan (pantau) + Hubungi Relawan |
| Formulir warga | Unggah foto wajib (untuk ML) | Hapus atau jadikan opsional; tambah langkah Kondisi rentan |
| Ukuran layar | Ada frame desktop/web | Semua frame mobile (misal 360×800) |
| Beranda relawan | Belum ada hitung mundur | Tambah `CountdownChip` 5 menit + sakelar Tersedia |
| Lacak | Status 3 tahap | Linimasa 4 tahap sesuai komponen bersama |

Setelah Figma diperbarui, ekspor ulang gambarnya dan ganti Gambar 3.45–3.51 di proposal.
