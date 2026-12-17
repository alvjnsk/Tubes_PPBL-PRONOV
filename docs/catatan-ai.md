# Catatan Penggunaan AI

Sebagian kode pada modul Permintaan Bantuan dan Relawan ditulis dengan bantuan **Claude Code**, sebuah asisten AI dari Anthropic. Kode tersebut ditinjau dan diuji oleh penulis.

## Bagian yang dibantu

- **Backend modul bantuan** (`floodsense_api`): API permintaan, verifikasi, penugasan, ketersediaan, dan profil relawan; skor prioritas SAW; pencocokan relawan; dan penjadwal.
- **Layar Flutter** (`floodsense_app`):
  - warga: ajukan permintaan dan lacak status;
  - admin: antrean verifikasi;
  - relawan: tugas, lokasi, dan lengkapi profil.
- **Peta**: pilih lokasi dan lihat lokasi permintaan.
- **Tes**: tes PHPUnit untuk backend dan tes widget Flutter.
- **Dokumentasi**: spesifikasi API (`04-API.md`).
