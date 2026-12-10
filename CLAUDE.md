# FloodSense — Modul Permintaan Bantuan & Relawan

Modul #3 FloodSense (Kota Bandung): warga minta bantuan banjir, sistem memberi skor prioritas SAW, lalu mencocokkan relawan terdekat.
Stack: Flutter 3.x (Android) + REST API Laravel 11 (Sanctum) + MySQL 8.

## Baca dulu sebelum ngoding
Semua spesifikasi ada di folder docs/. Ikuti urutan nomor file (01 sampai 07):
PRD, Desain Teknis, Database, API, Layar, Pengujian, Backlog.

## Aturan penting
- Nama tabel dan kolom WAJIB sama dengan docs/03-Database.md (skema gabungan tim).
- Tidak ada machine learning dan tidak ada verifikasi admin.
- Status permintaan: Permintaan Diterima, Relawan Ditemukan, Dalam Perjalanan, Selesai.
- Logika SAW, Haversine, dan pencocokan ditaruh di kelas Service, bukan di controller.
- Jangan ubah migration yang sudah ada; buat migration baru.
- Jangan commit .env.
- Satu item backlog per branch, sesuai docs/07-Backlog.md.
- Setelah selesai, jalankan php artisan test atau flutter test.
