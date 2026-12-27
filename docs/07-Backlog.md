# Backlog Sprint & Aturan Kerja Tim — Modul Permintaan Bantuan & Relawan

Dec 10, 2026 · @L

Pekerjaan modul dibagi ke 4 sprint: persiapan, API data dan permintaan, API rekomendasi dan status, lalu layar Flutter dan pengujian. Ubah kolom Status tiap kali tugas berpindah tahap.

## Urutan dokumen dan kerja

Dokumen dibaca dan dikerjakan berurutan. Tiap langkah memakai hasil langkah sebelumnya.

| No | Dokumen / tahap | Dipakai untuk | Penanggung jawab |
| --- | --- | --- | --- |
| 1 | Proposal v12 | Dasar akademik, use case, diagram | Laila |
| 2 | PRD | Apa yang dibangun dan batasannya | Laila |
| 3 | Desain Teknis Sistem | Arsitektur, struktur folder, alur backend, SAW | Laila + tim |
| 4 | Desain Database & Kamus Data | Migration dan seeder | Laila (modul 3) + pemilik tabel bersama |
| 5 | Spesifikasi API | Kontrak backend ↔ Flutter | Laila |
| 6 | Spesifikasi Layar & Alur | Membangun UI Flutter, revisi Figma | Laila |
| 7 | Rencana Pengujian | Unit test, black box, UAT | Laila |
| 8 | Backlog & aturan kerja (dokumen ini) | Membagi kerja per sprint | Seluruh tim |
| 9 | Rilis | APK + backend online untuk demo dan UAT | Seluruh tim |

Tabel bersama (`users`, `sensor`, `riwayat_sensor`, `notifikasi`) disepakati dulu dengan Deandra, Calista, dan Alvin sebelum migration dibuat.

## Backlog sprint modul Permintaan Bantuan & Relawan

Satu sprint = 2 minggu. Ubah kolom Status saat mengerjakan. Ukuran: S (≤ 1 hari), M (2–3 hari), L (≥ 4 hari).

| ID | Sprint | Item | Ukuran | Status |
| --- | --- | --- | --- | --- |
| PB-01 | 1 | Setup proyek Laravel 11 + Sanctum + repo Git | S | Belum |
| PB-02 | 1 | Migration + seeder 8 tabel modul | M | Belum |
| PB-03 | 1 | Setup proyek Flutter (struktur folder, dio, provider, tema) | S | Belum |
| PB-04 | 1 | API + layar Registrasi/Login/Logout | M | Belum |
| PB-05 | 2 | `SawService` + unit test 3 vektor | M | Belum |
| PB-06 | 2 | POST /permintaan + kode FS-YYMM-NNNN | M | Belum |
| PB-07 | 2 | Formulir 4 langkah + layar Permintaan Terkirim | L | Belum |
| PB-08 | 2 | GET /lacak/{kode} + layar Lacak + Riwayat | M | Belum |
| PB-09 | 3 | Profil relawan + sakelar ketersediaan | M | Belum |
| PB-10 | 3 | `MatchingService` (Haversine 5/10 km) | M | Belum |
| PB-11 | 3 | Terima/tolak penugasan + hitung mundur | M | Belum |
| PB-12 | 3 | Scheduler kedaluwarsa + pencocokan ulang 5 menit | M | Belum |
| PB-13 | 3 | Tugas Aktif: Berangkat → Selesai + riwayat\_status | M | Belum |
| PB-14 | 4 | Notifikasi dalam aplikasi | S | Belum |
| PB-15 | 4 | Dashboard, Daftar, Detail permintaan admin | L | Belum |
| PB-16 | 4 | Kelola relawan (admin) | M | Belum |
| PB-17 | 4 | Peta permintaan + integrasi data sensor | M | Belum |
| PB-18 | 5 | Black box BB-01–BB-14 + perbaikan bug | L | Belum |
| PB-19 | 5 | Deploy backend + build APK | M | Belum |
| PB-20 | 5 | UAT 17 responden + rekap | M | Belum |

## Aturan Git

Satu repo untuk backend (`floodsense-api`) dan satu untuk aplikasi (`floodsense-app`). Branch `main` hanya berisi kode yang sudah lulus review.

**Branch**

| Jenis | Format | Contoh |
| --- | --- | --- |
| Fitur | `feat/<modul>-<singkat>` | `feat/bantuan-saw` |
| Perbaikan | `fix/<modul>-<singkat>` | `fix/bantuan-kode-duplikat` |
| Dokumen | `docs/<singkat>` | `docs/readme-setup` |

Alur: `main` → `develop` → branch fitur. Gabungkan ke `develop` lewat PR; `develop` ke `main` di akhir sprint.

**Commit**

- Format: `tipe: deskripsi singkat`, misal `feat: hitung skor SAW saat permintaan dibuat`.
- Tipe: feat, fix, refactor, test, docs, chore.
- Satu commit = satu perubahan yang masuk akal.

**Pull request**

- Judul sama dengan ID backlog, misal `PB-05 SawService + unit test`.
- Isi: apa yang berubah, cara mengetes, tangkapan layar bila ada UI.
- Minimal 1 anggota lain menyetujui sebelum digabung.
- `php artisan test` atau `flutter test` wajib lulus.

**Migration**

- Jangan pernah mengubah file migration yang sudah digabung ke `develop`; buat migration baru.
- Nama tabel dan kolom mengikuti Desain Database & Kamus Data.
- Perubahan tabel bersama diumumkan dulu ke grup tim.

**Rahasia**: file `.env` tidak boleh di-commit. Bagikan `.env.example` saja.

## Definition of Done

Satu item backlog baru boleh diubah ke Selesai jika semua poin ini terpenuhi.

- Kode sudah digabung ke `develop` lewat PR yang disetujui.
- Endpoint sesuai Spesifikasi API (URL, isi, kode status).
- Layar sesuai Spesifikasi Layar, termasuk kondisi memuat, kosong, dan gagal.
- Test terkait lulus; untuk logika (SAW, pencocokan, status) ada unit test.
- Diuji manual di HP Android nyata, bukan hanya emulator.
- Tidak ada error baru di log Laravel atau konsol Flutter.
- Dokumen ikut diperbarui bila ada perubahan kolom, endpoint, atau layar.
