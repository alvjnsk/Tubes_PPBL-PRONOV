import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'lokasi_service.dart';

// Warna mengikuti docs/05-Layar; "Menunggu Verifikasi" dan "Ditolak" belum ada di docs.
const kategoriBantuan = <String, String>{'evakuasi': 'Evakuasi', 'makanan': 'Makanan', 'air_bersih': 'Air bersih', 'obat': 'Obat-obatan', 'penyelamatan': 'Penyelamatan'};
const kondisiRentan = <String, String>{'lansia': 'Lansia', 'anak': 'Anak-anak', 'ibu_hamil': 'Ibu hamil', 'disabilitas': 'Disabilitas', 'sakit': 'Sakit'};
const kotaBandungLat = -6.9175, kotaBandungLng = 107.6191;

Color warnaTingkat(String? t) => switch (t) { 'Darurat' => const Color(0xFFD32F2F), 'Tinggi' => const Color(0xFFF57C00), 'Rendah' => const Color(0xFF388E3C), _ => const Color(0xFFFBC02D) };
Color warnaStatus(String? s) => switch (s) {
      'Permintaan Diterima' => const Color(0xFF1976D2),
      'Relawan Ditemukan' => const Color(0xFF7B1FA2),
      'Dalam Perjalanan' => const Color(0xFFF57C00),
      'Selesai' => const Color(0xFF388E3C),
      'Ditolak' => const Color(0xFF9C2424),
      _ => const Color(0xFF66677C),
    };
String labelDari(Map<String, String> peta, Object? kode) => peta[kode] ?? kode.toString();
String formatJarak(num km) => '${km.toStringAsFixed(1).replaceAll('.', ',')} km';

/// Waktu ISO 8601 dari API ditampilkan dalam WIB (UTC+7).
String formatWaktu(String? iso) {
  final t = DateTime.tryParse(iso ?? '');
  if (t == null) return '-';
  final w = t.toUtc().add(const Duration(hours: 7));
  String d(int n) => n.toString().padLeft(2, '0');
  return '${d(w.day)}/${d(w.month)}/${w.year} ${d(w.hour)}:${d(w.minute)} WIB';
}

/// Lencana berwarna (status atau tingkat prioritas). Teks gelap di atas kuning agar terbaca.
class Lencana extends StatelessWidget {
  final String teks; final Color warna;
  const Lencana(this.teks, this.warna, {super.key});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(30)), child: Text(teks, style: TextStyle(color: warna.computeLuminance() > 0.5 ? const Color(0xFF3B2F00) : Colors.white, fontSize: 12, fontWeight: FontWeight.w700)));
}

/// Satu baris info dengan ikon kecil di kiri.
class BarisIkon extends StatelessWidget {
  final IconData ikon; final String teks;
  const BarisIkon(this.ikon, this.teks, {super.key});
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(ikon, size: 16, color: context.palet.redup), const SizedBox(width: 8), Expanded(child: Text(teks, style: const TextStyle(fontSize: 13)))]));
}

/// Tombol "Gunakan lokasi saya": minta izin, ambil posisi, lalu panggil [onLokasi] bila di dalam Kota Bandung.
class TombolLokasiSaya extends StatefulWidget {
  final LokasiService service;
  final void Function(double lat, double lng) onLokasi;
  const TombolLokasiSaya({super.key, required this.service, required this.onLokasi});
  @override State<TombolLokasiSaya> createState() => _TombolLokasiSayaState();
}

class _TombolLokasiSayaState extends State<TombolLokasiSaya> {
  bool busy = false;

  Future<void> ambil() async {
    if (busy) return;
    setState(() => busy = true);
    LokasiHasil hasil;
    try { hasil = await widget.service.ambilLokasi(); } catch (_) { hasil = const LokasiHasil.gagal(LokasiGalat.tidakDiketahui); }
    if (!mounted) return;
    setState(() => busy = false);
    String pesan = hasil.pesan;
    if (hasil.berhasil) {
      if (dalamKotaBandung(hasil.latitude!, hasil.longitude!)) { widget.onLokasi(hasil.latitude!, hasil.longitude!); pesan = 'Lokasi Anda sudah diisikan.'; }
      else { pesan = 'Lokasi Anda di luar Kota Bandung, jadi tidak diisikan. Isi koordinat secara manual.'; }
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton.icon(
    onPressed: busy ? null : ambil,
    icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location, size: 19),
    label: Text(busy ? 'Mengambil lokasi...' : 'Gunakan lokasi saya'),
    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
  ));
}
