import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/api.dart';
import '../../core/bilah_sinkron.dart';
import '../../core/cubit_data.dart';
import '../../core/theme.dart';
import 'ajukan_permintaan_page.dart';
import 'cubits/status_bantuan_cubit.dart';
import 'tampilan_bantuan.dart';

class LacakStatusPage extends StatelessWidget {
  final Api api;
  final bool baruTerkirim;
  const LacakStatusPage({super.key, required this.api, this.baruTerkirim = false});

  @override Widget build(BuildContext context) => BlocProvider(
    create: (_) => StatusBantuanCubit(api)..buka(),
    child: PantauKoneksi<StatusBantuanCubit>(child: _TampilanStatus(baruTerkirim)),
  );
}

class _TampilanStatus extends StatelessWidget {
  final bool baruTerkirim;
  const _TampilanStatus(this.baruTerkirim);

  void ajukan(BuildContext context) {
    final api = context.read<StatusBantuanCubit>().api;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AjukanPermintaanPage(api: api)));
  }

  List<String> _daftar(Object? v, Map<String, String> peta) => [for (final k in (v as List? ?? const [])) labelDari(peta, k)];

  Widget kartu(BuildContext context, List<Widget> anak) => Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: context.palet.kartu, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: anak));
  Widget badge(String teks, Color warna) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(30)), child: Text(teks, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)));
  Widget baris(BuildContext context, String k, String v) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 110, child: Text(k, style: TextStyle(color: context.palet.redup, fontSize: 12))), Expanded(child: Text(v, style: const TextStyle(fontSize: 13)))]));

  Widget kosong(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [
    CircleAvatar(radius: 34, backgroundColor: context.palet.lembut, child: Icon(Icons.inbox_outlined, color: context.palet.biru, size: 32)), const SizedBox(height: 16),
    const Text('Belum ada permintaan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), const SizedBox(height: 6),
    Text('Anda belum mengajukan permintaan bantuan.', style: TextStyle(color: context.palet.redup)), const SizedBox(height: 20),
    FilledButton(onPressed: () => ajukan(context), child: const Text('Ajukan Permintaan')),
  ]));

  Widget galat(BuildContext context, String error) => Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [
    Icon(Icons.cloud_off_outlined, size: 40, color: context.palet.redup), const SizedBox(height: 12),
    Text(error, textAlign: TextAlign.center, style: TextStyle(color: context.palet.galat)), const SizedBox(height: 16),
    OutlinedButton(onPressed: context.read<StatusBantuanCubit>().cobaLagi, child: const Text('Coba lagi')),
  ]));

  Widget detail(BuildContext context, Map<String, dynamic> d) {
    final status = d['status_bantuan']?.toString() ?? '-', tingkat = d['tingkat_prioritas']?.toString();
    final relawan = d['relawan'] is Map ? Map<String, dynamic>.from(d['relawan'] as Map) : null;
    final riwayat = [for (final r in (d['riwayat'] as List? ?? const [])) Map<String, dynamic>.from(r as Map)];
    final tutup = status == 'Selesai' || status == 'Ditolak';
    final kode = d['kode_permintaan']?.toString() ?? '-';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (baruTerkirim) Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: context.palet.suksesLatar, borderRadius: BorderRadius.circular(9)), child: Text('Permintaan terkirim. Simpan kodenya untuk melacak.', style: TextStyle(color: context.palet.sukses, fontSize: 12, fontWeight: FontWeight.w600))),
      kartu(context, [
        Text('Kode permintaan', style: TextStyle(color: context.palet.redup, fontSize: 12)),
        Row(children: [Expanded(child: Text(kode, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.palet.tinta))), IconButton(tooltip: 'Salin kode', icon: const Icon(Icons.copy_outlined, size: 19), onPressed: () { Clipboard.setData(ClipboardData(text: kode)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kode disalin'))); })]),
        Wrap(spacing: 8, runSpacing: 6, children: [badge(status, warnaStatus(status)), if (tingkat != null) badge('$tingkat · skor ${d['skor_prioritas']}', warnaTingkat(tingkat))]),
      ]),
      if (relawan != null) kartu(context, [
        const Text('Relawan bertugas', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
        Row(children: [CircleAvatar(backgroundColor: context.palet.lembut, child: Icon(Icons.volunteer_activism_outlined, color: context.palet.biru)), const SizedBox(width: 12), Expanded(child: Text('${relawan['nama']}', style: const TextStyle(fontWeight: FontWeight.w700))), if (relawan['jarak_km'] is num) Text(formatJarak(relawan['jarak_km'] as num), style: TextStyle(color: context.palet.redup))]),
      ]),
      kartu(context, [
        const Text('Rincian permintaan', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
        baris(context, 'Jumlah orang', '${d['jumlah_orang']}'),
        baris(context, 'Kategori', _daftar(d['kategori_bantuan'], kategoriBantuan).join(', ')),
        if ((d['kondisi_rentan'] as List? ?? const []).isNotEmpty) baris(context, 'Kondisi rentan', _daftar(d['kondisi_rentan'], kondisiRentan).join(', ')),
        baris(context, 'Lokasi', [d['kelurahan'], d['kecamatan']].where((e) => e != null && '$e'.isNotEmpty).join(', ')),
        if (d['ketinggian_air'] != null) baris(context, 'Tinggi air', '${d['ketinggian_air']} cm'),
        baris(context, 'Diajukan', formatWaktu(d['dibuat_pada']?.toString())),
      ]),
      kartu(context, [
        const Text('Riwayat status', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10),
        for (var i = 0; i < riwayat.length; i++) timeline(context, riwayat[i], terakhir: i == riwayat.length - 1),
      ]),
      if (tutup) FilledButton(onPressed: () => ajukan(context), child: const Text('Ajukan Permintaan Baru')),
    ]);
  }

  Widget timeline(BuildContext context, Map<String, dynamic> r, {required bool terakhir}) {
    final warna = warnaStatus(r['status']?.toString());
    final catatan = r['catatan']?.toString() ?? '';
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(width: 22, child: Column(children: [Container(width: 12, height: 12, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(color: warna, shape: BoxShape.circle)), if (!terakhir) Expanded(child: Container(width: 2, color: context.palet.lembut))])),
      Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${r['status']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(formatWaktu(r['waktu']?.toString()), style: TextStyle(color: context.palet.redup, fontSize: 11)),
        if (catatan.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(catatan, style: const TextStyle(fontSize: 12))),
      ]))),
    ]));
  }

  @override Widget build(BuildContext context) => BlocBuilder<StatusBantuanCubit, StatusBantuanState>(builder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Status Bantuan')),
    body: SafeArea(child: RefreshIndicator(onRefresh: context.read<StatusBantuanCubit>().sinkron, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [
      if (state.loading) const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator()))
      else if (state.error != null) galat(context, state.error!)
      else ...[
        BilahSinkron(offline: state.offline, waktu: state.waktuSinkron),
        if (state.permintaan == null) kosong(context) else detail(context, state.permintaan!),
      ],
    ]))),
  ));
}
