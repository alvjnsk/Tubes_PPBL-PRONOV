import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import '../../core/api.dart';
import '../../core/bilah_sinkron.dart';
import '../../core/cubit_data.dart';
import '../../core/theme.dart';
import 'cubits/antrean_cubit.dart';
import 'peta_bantuan.dart';
import 'tampilan_bantuan.dart';

class AntreanVerifikasiPage extends StatelessWidget {
  final Api api;
  final TileProvider? tileProvider;
  const AntreanVerifikasiPage({super.key, required this.api, this.tileProvider});

  @override Widget build(BuildContext context) => BlocProvider(
    create: (_) => AntreanCubit(api)..buka(),
    child: PantauKoneksi<AntreanCubit>(child: _TampilanAntrean(tileProvider)),
  );
}

class _TampilanAntrean extends StatelessWidget {
  final TileProvider? tileProvider;
  const _TampilanAntrean(this.tileProvider);

  Future<void> tolak(BuildContext context, Map<String, dynamic> p) async {
    final alasan = await showDialog<String>(context: context, builder: (_) => _DialogAlasan(kode: '${p['kode_permintaan']}'));
    if (alasan != null && context.mounted) await context.read<AntreanCubit>().tolak(p, alasan);
  }

  Widget baris(BuildContext context, IconData ikon, String teks) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(ikon, size: 16, color: context.palet.redup), const SizedBox(width: 8), Expanded(child: Text(teks, style: const TextStyle(fontSize: 13)))]));

  Widget kartu(BuildContext context, AntreanState state, Map<String, dynamic> p) {
    final id = (p['id_bantuan'] as num).toInt(), sibuk = state.proses.contains(id);
    final tingkat = p['tingkat_prioritas']?.toString();
    final rentan = [for (final k in (p['kondisi_rentan'] as List? ?? const [])) labelDari(kondisiRentan, k)];
    final lokasi = [p['kelurahan'], p['kecamatan']].where((e) => e != null && '$e'.isNotEmpty).join(', ');
    final lokasiPeta = titikDari(p['latitude'], p['longitude']);
    final nama = (p['warga'] is Map ? (p['warga'] as Map)['name'] : null)?.toString();
    return Container(key: Key('kartu-$id'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: context.palet.kartu, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('${p['kode_permintaan']}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: context.palet.tinta))), Lencana('${tingkat ?? '-'} · skor ${p['skor_prioritas']}', warnaTingkat(tingkat))]),
      const SizedBox(height: 12),
      baris(context, Icons.groups_outlined, '${p['jumlah_orang']} orang${nama == null ? '' : ' · $nama'}'),
      baris(context, Icons.inventory_2_outlined, [for (final k in (p['kategori_bantuan'] as List? ?? const [])) labelDari(kategoriBantuan, k)].join(', ')),
      if (rentan.isNotEmpty) baris(context, Icons.warning_amber_outlined, 'Rentan: ${rentan.join(', ')}'),
      baris(context, Icons.place_outlined, lokasi.isEmpty ? '-' : lokasi),
      baris(context, Icons.schedule_outlined, formatWaktu(p['dibuat_pada']?.toString())),
      if (lokasiPeta != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PetaPermintaanPage(tileProvider: tileProvider, titik: [TitikPeta(lokasiPeta, '${p['kode_permintaan']} · ${tingkat ?? '-'}', warnaTingkat(tingkat))]))), icon: const Icon(Icons.map_outlined, size: 19), label: const Text('Lihat di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: sibuk ? null : () => tolak(context, p), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: context.palet.galat), child: const Text('Tolak'))),
        const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: sibuk ? null : () => context.read<AntreanCubit>().verifikasi(p), child: sibuk ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Verifikasi'))),
      ]),
    ]));
  }

  Widget isi(BuildContext context, AntreanState state) {
    if (state.loading) return const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator()));
    if (state.error != null) return Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [Icon(Icons.cloud_off_outlined, size: 40, color: context.palet.redup), const SizedBox(height: 12), Text(state.error!, textAlign: TextAlign.center, style: TextStyle(color: context.palet.galat)), const SizedBox(height: 16), OutlinedButton(onPressed: context.read<AntreanCubit>().muatUlang, child: const Text('Coba lagi'))]));
    if (state.items.isEmpty) return Padding(padding: EdgeInsets.only(top: 60), child: Column(children: [CircleAvatar(radius: 34, backgroundColor: context.palet.lembut, child: Icon(Icons.task_alt, color: context.palet.biru, size: 32)), SizedBox(height: 16), Text('Belum ada permintaan menunggu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), SizedBox(height: 6), Text('Semua permintaan sudah diverifikasi.', style: TextStyle(color: context.palet.redup))]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final p in state.items) kartu(context, state, p),
      if (state.halaman < state.halamanAkhir) OutlinedButton(onPressed: state.memuatLagi ? null : context.read<AntreanCubit>().muatBerikut, child: state.memuatLagi ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Muat berikutnya')),
    ]);
  }

  @override Widget build(BuildContext context) => BlocConsumer<AntreanCubit, AntreanState>(
    listenWhen: (_, s) => s.pesan != null,
    listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pesan!))),
    builder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Antrean Verifikasi'), actions: [IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: state.loading ? null : context.read<AntreanCubit>().muatUlang)]),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: RefreshIndicator(onRefresh: context.read<AntreanCubit>().sinkron, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [if (!state.loading && state.error == null) BilahSinkron(offline: state.offline, waktu: state.waktuSinkron), isi(context, state)]))))),
  ));
}

class _DialogAlasan extends StatefulWidget {
  final String kode;
  const _DialogAlasan({required this.kode});
  @override State<_DialogAlasan> createState() => _DialogAlasanState();
}

class _DialogAlasanState extends State<_DialogAlasan> {
  final form = GlobalKey<FormState>();
  final alasan = TextEditingController();
  @override void dispose() { alasan.dispose(); super.dispose(); }
  String? cek(String? v) { final n = (v ?? '').trim().length; return n < 5 ? 'Alasan minimal 5 karakter.' : n > 255 ? 'Alasan maksimal 255 karakter.' : null; }
  @override Widget build(BuildContext context) => AlertDialog(
    title: Text('Tolak ${widget.kode}'),
    content: Form(key: form, child: TextFormField(key: const Key('alasan'), controller: alasan, validator: cek, maxLines: 3, decoration: const InputDecoration(labelText: 'Alasan penolakan', hintText: 'Jelaskan alasan (5–255 karakter)'))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
      FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: () { if (form.currentState!.validate()) Navigator.pop(context, alasan.text.trim()); }, child: const Text('Tolak permintaan')),
    ],
  );
}
