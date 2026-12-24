import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import 'ajukan_permintaan_page.dart';
import 'tampilan_bantuan.dart';

class LacakStatusPage extends StatefulWidget {
  final Api api;
  final bool baruTerkirim;
  const LacakStatusPage({super.key, required this.api, this.baruTerkirim = false});
  @override State<LacakStatusPage> createState() => _LacakStatusPageState();
}

class _LacakStatusPageState extends State<LacakStatusPage> {
  Map<String, dynamic>? data;
  String? error;
  bool loading = true;

  @override void initState() { super.initState(); muat(); }

  Future<void> muat() async {
    setState(() => error = null);
    try {
      final r = await widget.api.request('/permintaan/saya');
      if (!mounted) return;
      setState(() { data = r['data'] is Map ? Map<String, dynamic>.from(r['data'] as Map) : null; loading = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { error = e.message; loading = false; });
    }
  }

  void ajukan() => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AjukanPermintaanPage(api: widget.api)));

  List<String> _daftar(Object? v, Map<String, String> peta) => [for (final k in (v as List? ?? const [])) labelDari(peta, k)];

  Widget kartu(List<Widget> anak) => Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: anak));
  Widget badge(String teks, Color warna) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(30)), child: Text(teks, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)));
  Widget baris(String k, String v) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 110, child: Text(k, style: const TextStyle(color: muted, fontSize: 12))), Expanded(child: Text(v, style: const TextStyle(fontSize: 13)))]));

  Widget kosong() => Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [
    const CircleAvatar(radius: 34, backgroundColor: pale, child: Icon(Icons.inbox_outlined, color: blue, size: 32)), const SizedBox(height: 16),
    const Text('Belum ada permintaan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), const SizedBox(height: 6),
    const Text('Anda belum mengajukan permintaan bantuan.', style: TextStyle(color: muted)), const SizedBox(height: 20),
    FilledButton(onPressed: ajukan, child: const Text('Ajukan Permintaan')),
  ]));

  Widget galat() => Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [
    const Icon(Icons.cloud_off_outlined, size: 40, color: muted), const SizedBox(height: 12),
    Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9C2424))), const SizedBox(height: 16),
    OutlinedButton(onPressed: () { setState(() => loading = true); muat(); }, child: const Text('Coba lagi')),
  ]));

  Widget detail(Map<String, dynamic> d) {
    final status = d['status_bantuan']?.toString() ?? '-', tingkat = d['tingkat_prioritas']?.toString();
    final relawan = d['relawan'] is Map ? Map<String, dynamic>.from(d['relawan'] as Map) : null;
    final riwayat = [for (final r in (d['riwayat'] as List? ?? const [])) Map<String, dynamic>.from(r as Map)];
    final tutup = status == 'Selesai' || status == 'Ditolak';
    final kode = d['kode_permintaan']?.toString() ?? '-';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.baruTerkirim) Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFE6F4EA), borderRadius: BorderRadius.circular(9)), child: const Text('Permintaan terkirim. Simpan kodenya untuk melacak.', style: TextStyle(color: Color(0xFF1E6B34), fontSize: 12, fontWeight: FontWeight.w600))),
      kartu([
        const Text('Kode permintaan', style: TextStyle(color: muted, fontSize: 12)),
        Row(children: [Expanded(child: Text(kode, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: navy))), IconButton(tooltip: 'Salin kode', icon: const Icon(Icons.copy_outlined, size: 19), onPressed: () { Clipboard.setData(ClipboardData(text: kode)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kode disalin'))); })]),
        Wrap(spacing: 8, runSpacing: 6, children: [badge(status, warnaStatus(status)), if (tingkat != null) badge('$tingkat · skor ${d['skor_prioritas']}', warnaTingkat(tingkat))]),
      ]),
      if (relawan != null) kartu([
        const Text('Relawan bertugas', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
        Row(children: [const CircleAvatar(backgroundColor: pale, child: Icon(Icons.volunteer_activism_outlined, color: blue)), const SizedBox(width: 12), Expanded(child: Text('${relawan['nama']}', style: const TextStyle(fontWeight: FontWeight.w700))), if (relawan['jarak_km'] is num) Text(formatJarak(relawan['jarak_km'] as num), style: const TextStyle(color: muted))]),
      ]),
      kartu([
        const Text('Rincian permintaan', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
        baris('Jumlah orang', '${d['jumlah_orang']}'),
        baris('Kategori', _daftar(d['kategori_bantuan'], kategoriBantuan).join(', ')),
        if ((d['kondisi_rentan'] as List? ?? const []).isNotEmpty) baris('Kondisi rentan', _daftar(d['kondisi_rentan'], kondisiRentan).join(', ')),
        baris('Lokasi', [d['kelurahan'], d['kecamatan']].where((e) => e != null && '$e'.isNotEmpty).join(', ')),
        if (d['ketinggian_air'] != null) baris('Tinggi air', '${d['ketinggian_air']} cm'),
        baris('Diajukan', formatWaktu(d['dibuat_pada']?.toString())),
      ]),
      kartu([
        const Text('Riwayat status', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10),
        for (var i = 0; i < riwayat.length; i++) timeline(riwayat[i], terakhir: i == riwayat.length - 1),
      ]),
      if (tutup) FilledButton(onPressed: ajukan, child: const Text('Ajukan Permintaan Baru')),
    ]);
  }

  Widget timeline(Map<String, dynamic> r, {required bool terakhir}) {
    final warna = warnaStatus(r['status']?.toString());
    final catatan = r['catatan']?.toString() ?? '';
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(width: 22, child: Column(children: [Container(width: 12, height: 12, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(color: warna, shape: BoxShape.circle)), if (!terakhir) Expanded(child: Container(width: 2, color: pale))])),
      Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${r['status']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(formatWaktu(r['waktu']?.toString()), style: const TextStyle(color: muted, fontSize: 11)),
        if (catatan.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(catatan, style: const TextStyle(fontSize: 12))),
      ]))),
    ]));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Status Bantuan'), backgroundColor: bg),
    body: SafeArea(child: RefreshIndicator(onRefresh: muat, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [
      if (loading) const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator()))
      else if (error != null) galat()
      else if (data == null) kosong()
      else detail(data!),
    ]))),
  );
}
