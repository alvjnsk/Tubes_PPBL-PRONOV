import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:latlong2/latlong.dart';
import '../../core/api.dart';
import '../../core/bilah_sinkron.dart';
import '../../core/cubit_data.dart';
import '../../core/theme.dart';
import 'cubits/tugas_relawan_cubit.dart';
import 'lengkapi_profil_page.dart';
import 'lokasi_service.dart';
import 'peta_bantuan.dart';
import 'tampilan_bantuan.dart';

class TugasRelawanPage extends StatelessWidget {
  final Api api;
  final LokasiService lokasi;
  final TileProvider? tileProvider;
  final DateTime Function()? sekarang; // jam tiruan di tes; bawaan: DateTime.now
  const TugasRelawanPage({super.key, required this.api, LokasiService? lokasi, this.tileProvider, this.sekarang}) : lokasi = lokasi ?? const LokasiService();

  @override Widget build(BuildContext context) => BlocProvider(
    create: (_) => TugasRelawanCubit(api, lokasi: lokasi, sekarang: sekarang ?? DateTime.now)..buka(),
    child: PantauKoneksi<TugasRelawanCubit>(child: _TampilanTugas(tileProvider)),
  );
}

class _TampilanTugas extends StatelessWidget {
  final TileProvider? tileProvider;
  const _TampilanTugas(this.tileProvider);

  Future<void> pilihDiPeta(BuildContext context) async {
    final cubit = context.read<TugasRelawanCubit>();
    final dipilih = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => PilihLokasiPage(awal: cubit.state.posisi, tileProvider: tileProvider)));
    if (dipilih != null && !cubit.isClosed) await cubit.simpanLokasi(dipilih);
  }

  Future<void> tolak(BuildContext context, Map<String, dynamic> t) async {
    final cubit = context.read<TugasRelawanCubit>();
    final kode = (t['permintaan'] as Map)['kode_permintaan'];
    final ya = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Tolak penugasan?'),
      content: Text('Tawaran $kode akan diteruskan ke relawan lain dan tidak bisa dibatalkan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Ya, tolak'))],
    ));
    if (ya == true && !cubit.isClosed) await cubit.aksi(t, 'tolak', 'Penugasan $kode ditolak.');
  }

  Future<void> bukaProfil(BuildContext context) async {
    final cubit = context.read<TugasRelawanCubit>();
    final tersimpan = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => LengkapiProfilPage(api: cubit.api)));
    if (tersimpan == true && !cubit.isClosed) await cubit.sinkron();
  }

  Widget kartuProfil(BuildContext context) => Container(key: const Key('peringatan-profil'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: context.palet.peringatanLatar, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const BarisIkon(Icons.warning_amber_outlined, 'Lengkapi keahlian agar Anda diprioritaskan untuk permintaan yang sesuai.'),
    const SizedBox(height: 6),
    FilledButton(onPressed: () => bukaProfil(context), child: const Text('Lengkapi Profil')),
  ]));

  Widget petaKecil(LatLng? p, bool offline) => ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(height: 150, child: IgnorePointer(child: PetaBantuan(
        key: ValueKey('${p?.latitude},${p?.longitude},$offline'), // tile yang gagal dimuat ulang saat kembali online
        titik: [if (p != null) TitikPeta(p, 'Posisi Anda', blue, ikon: Icons.person_pin_circle)],
        pusat: p ?? pusatBandung, zoom: p == null ? 12 : 15, tileProvider: tileProvider,
      ))));

  String _jam(DateTime w) => '${w.hour.toString().padLeft(2, '0')}.${w.minute.toString().padLeft(2, '0')}';

  Widget kartuLokasi(BuildContext context, TugasRelawanState state) {
    final status = state.ketersediaan?['status_ketersediaan']?.toString();
    final bertugas = state.bertugas;
    final warna = switch (status) { 'Tersedia' => const Color(0xFF388E3C), 'Bertugas' => const Color(0xFFF57C00), _ => const Color(0xFF66677C) };
    final p = state.posisi, sibuk = state.sibukLokasi != null;
    return Container(margin: const EdgeInsets.only(bottom: 18), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: context.palet.kartu, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Expanded(child: Text('Lokasi saya', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), if (status != null) Lencana(status, warna)]),
      const SizedBox(height: 10),
      if (state.errorKet != null) Text(state.errorKet!, style: TextStyle(color: context.palet.galat, fontSize: 12))
      else ...[
        if (!bertugas || p != null) ...[petaKecil(p, state.offline), const SizedBox(height: 10)],
        if (bertugas) Text('Anda sedang bertugas, jadi lokasi dan status tidak bisa diubah. Status kembali Tersedia otomatis setelah tugas selesai.', style: TextStyle(color: context.palet.redup, fontSize: 12))
        else ...[
          if (sibuk) Row(children: [const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 8), Text(state.sibukLokasi!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))])
          else if (state.waktuLokasi != null) Text('Lokasi diperbarui pukul ${_jam(state.waktuLokasi!)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          Padding(padding: EdgeInsets.only(top: 4), child: Text('Lokasi dipakai untuk mencocokkan Anda dengan permintaan terdekat.', style: TextStyle(color: context.palet.redup, fontSize: 11))),
        ],
        if (state.errorLokasi != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(state.errorLokasi!, style: TextStyle(color: context.palet.galat, fontSize: 12))),
        if (!bertugas) Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(spacing: 10, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: sibuk ? null : context.read<TugasRelawanCubit>().perbaruiLokasi, icon: const Icon(Icons.refresh, size: 18), label: const Text('Perbarui lokasi'), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40))),
          if (state.gpsGagal) OutlinedButton.icon(onPressed: sibuk ? null : () => pilihDiPeta(context), icon: const Icon(Icons.map_outlined, size: 18), label: const Text('Pilih di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40))),
        ])),
      ],
    ]));
  }

  void lihatPeta(BuildContext context, LatLng? posisi, LatLng lokasi, String kode, String? tingkat) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PetaPermintaanPage(tileProvider: tileProvider, titik: [
      TitikPeta(lokasi, '$kode · ${tingkat ?? '-'}', warnaTingkat(tingkat)),
      if (posisi != null) TitikPeta(posisi, 'Posisi Anda', blue, ikon: Icons.person_pin_circle),
    ])));
  }

  Widget kartuTugas(BuildContext context, TugasRelawanState state, Map<String, dynamic> t) {
    final aksi = context.read<TugasRelawanCubit>().aksi;
    final id = (t['id_penugasan'] as num).toInt(), sibuk = state.proses.contains(id);
    final p = Map<String, dynamic>.from(t['permintaan'] as Map);
    final statusTugas = t['status_penugasan']?.toString(), statusBantuan = p['status_bantuan']?.toString(), tingkat = p['tingkat_prioritas']?.toString();
    final rentan = [for (final k in (p['kondisi_rentan'] as List? ?? const [])) labelDari(kondisiRentan, k)];
    final lokasi = [p['kelurahan'], p['kecamatan']].where((e) => e != null && '$e'.isNotEmpty).join(', ');
    final kode = '${p['kode_permintaan']}';
    final lokasiPeta = titikDari(p['latitude'], p['longitude']);
    Widget spin() => const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white));
    // Sesuai PenugasanService: terima/tolak untuk Menunggu Respons; berangkat untuk Diterima + Relawan Ditemukan; selesai untuk Diterima + Dalam Perjalanan.
    Widget? tombol;
    if (statusTugas == 'Menunggu Respons') {
      tombol = Row(children: [
        Expanded(child: OutlinedButton(onPressed: sibuk ? null : () => tolak(context, t), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: context.palet.galat), child: const Text('Tolak'))), const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: sibuk ? null : () => aksi(t, 'terima', 'Penugasan $kode diterima.'), child: sibuk ? spin() : const Text('Terima'))),
      ]);
    } else if (statusTugas == 'Diterima' && statusBantuan == 'Relawan Ditemukan') {
      tombol = FilledButton(onPressed: sibuk ? null : () => aksi(t, 'berangkat', 'Status $kode: dalam perjalanan.'), child: sibuk ? spin() : const Text('Berangkat'));
    } else if (statusTugas == 'Diterima' && statusBantuan == 'Dalam Perjalanan') {
      tombol = FilledButton(onPressed: sibuk ? null : () => aksi(t, 'selesai', 'Penugasan $kode selesai.'), child: sibuk ? spin() : const Text('Selesai'));
    }
    return Container(key: Key('tugas-$id'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: context.palet.kartu, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(kode, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: context.palet.tinta))), Lencana('${tingkat ?? '-'} · skor ${p['skor_prioritas']}', warnaTingkat(tingkat))]),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 6, children: [Lencana(statusTugas ?? '-', statusTugas == 'Menunggu Respons' ? const Color(0xFF1976D2) : warnaStatus(statusBantuan)), if (statusTugas == 'Diterima' && statusBantuan != null) Lencana(statusBantuan, warnaStatus(statusBantuan))]),
      const SizedBox(height: 12),
      if (t['jarak_km'] is num) BarisIkon(Icons.near_me_outlined, 'Jarak ${formatJarak(t['jarak_km'] as num)}'),
      BarisIkon(Icons.groups_outlined, '${p['jumlah_orang']} orang'),
      BarisIkon(Icons.inventory_2_outlined, [for (final k in (p['kategori_bantuan'] as List? ?? const [])) labelDari(kategoriBantuan, k)].join(', ')),
      if (rentan.isNotEmpty) BarisIkon(Icons.warning_amber_outlined, 'Rentan: ${rentan.join(', ')}'),
      BarisIkon(Icons.place_outlined, lokasi.isEmpty ? '-' : lokasi),
      if (lokasiPeta != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: OutlinedButton.icon(onPressed: () => lihatPeta(context, state.posisiServer, lokasiPeta, kode, tingkat), icon: const Icon(Icons.map_outlined, size: 19), label: const Text('Lihat di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)))),
      if (tombol != null) ...[const SizedBox(height: 10), tombol],
    ]));
  }

  Widget daftar(BuildContext context, TugasRelawanState state) {
    final tugas = state.tugas ?? const [];
    if (state.errorDaftar != null) return Padding(padding: const EdgeInsets.only(top: 30), child: Column(children: [Icon(Icons.cloud_off_outlined, size: 40, color: context.palet.redup), const SizedBox(height: 12), Text(state.errorDaftar!, textAlign: TextAlign.center, style: TextStyle(color: context.palet.galat)), const SizedBox(height: 16), OutlinedButton(onPressed: context.read<TugasRelawanCubit>().muatUlang, child: const Text('Coba lagi'))]));
    if (tugas.isEmpty) return Padding(padding: EdgeInsets.only(top: 30), child: Column(children: [CircleAvatar(radius: 34, backgroundColor: context.palet.lembut, child: Icon(Icons.assignment_outlined, color: context.palet.biru, size: 32)), SizedBox(height: 16), Text('Belum ada penugasan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), SizedBox(height: 6), Text('Tawaran tugas akan muncul di sini.', style: TextStyle(color: context.palet.redup))]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final t in tugas) kartuTugas(context, state, t)]);
  }

  @override Widget build(BuildContext context) => BlocConsumer<TugasRelawanCubit, TugasRelawanState>(
    listenWhen: (_, s) => s.pesan != null,
    listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pesan!))),
    builder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Tugas Relawan'), actions: [IconButton(tooltip: 'Profil relawan', icon: const Icon(Icons.person_outline), onPressed: () => bukaProfil(context)), IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: state.loading ? null : context.read<TugasRelawanCubit>().muatUlang)]),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: RefreshIndicator(onRefresh: context.read<TugasRelawanCubit>().sinkron, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [
      if (state.loading) const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator())) else ...[BilahSinkron(offline: state.offline, waktu: state.waktuSinkron), if (state.profilBelumLengkap) kartuProfil(context), kartuLokasi(context, state), const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Penugasan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), daftar(context, state)],
    ]))))),
  ));
}
