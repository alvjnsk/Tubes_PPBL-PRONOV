import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:latlong2/latlong.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import 'cubits/ajukan_permintaan_cubit.dart';
import 'lacak_status_page.dart';
import 'lokasi_service.dart';
import 'peta_bantuan.dart';
import 'tampilan_bantuan.dart';

class AjukanPermintaanPage extends StatelessWidget {
  final Api api;
  final LokasiService lokasi;
  final TileProvider? tileProvider;
  const AjukanPermintaanPage({super.key, required this.api, LokasiService? lokasi, this.tileProvider}) : lokasi = lokasi ?? const LokasiService();

  @override Widget build(BuildContext context) => BlocProvider(create: (_) => AjukanPermintaanCubit(api), child: _FormPermintaan(lokasi, tileProvider));
}

class _FormPermintaan extends StatefulWidget {
  final LokasiService lokasi;
  final TileProvider? tileProvider;
  const _FormPermintaan(this.lokasi, this.tileProvider);
  @override State<_FormPermintaan> createState() => _FormPermintaanState();
}

class _FormPermintaanState extends State<_FormPermintaan> {
  final form = GlobalKey<FormState>();
  final jumlah = TextEditingController(text: '1'), kecamatan = TextEditingController(), kelurahan = TextEditingController(), deskripsi = TextEditingController();
  final lat = TextEditingController(text: '$kotaBandungLat'), lng = TextEditingController(text: '$kotaBandungLng');
  final kategori = <String>{}, rentan = <String>{};
  bool kategoriKosong = false;

  @override void dispose() { for (final c in [jumlah, kecamatan, kelurahan, deskripsi, lat, lng]) { c.dispose(); } super.dispose(); }

  String? _wajib(String? v) => (v ?? '').trim().isEmpty ? 'Wajib diisi' : null;
  String? _jumlah(String? v) { final n = int.tryParse((v ?? '').trim()); return n == null || n < 1 ? 'Jumlah orang minimal 1' : null; }
  double? _angka(String v) => double.tryParse(v.trim().replaceAll(',', '.'));
  String? _koordinat(String? v) => _angka(v ?? '') == null ? 'Isi dengan angka' : null;

  void submit() {
    final valid = form.currentState!.validate();
    setState(() => kategoriKosong = kategori.isEmpty);
    if (!valid || kategori.isEmpty) return;
    context.read<AjukanPermintaanCubit>().kirim({
      'jumlah_orang': int.parse(jumlah.text.trim()),
      'kategori_bantuan': kategori.toList(),
      'latitude': _angka(lat.text), 'longitude': _angka(lng.text),
      'kecamatan': kecamatan.text.trim(),
      if (rentan.isNotEmpty) 'kondisi_rentan': rentan.toList(),
      if (kelurahan.text.trim().isNotEmpty) 'kelurahan': kelurahan.text.trim(),
      if (deskripsi.text.trim().isNotEmpty) 'deskripsi': deskripsi.text.trim(),
    });
  }

  void _lihatStatus({bool baruTerkirim = false}) {
    final api = context.read<AjukanPermintaanCubit>().api;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LacakStatusPage(api: api, baruTerkirim: baruTerkirim)));
  }

  Future<void> _sudahAda(String pesan, String? kode) async {
    final lihat = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Permintaan masih aktif'),
      content: Text(kode == null ? pesan : '$pesan\n\nKode permintaan aktif: $kode'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tutup')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Lihat status'))],
    ));
    if (lihat == true && mounted) _lihatStatus();
  }

  Future<void> pilihDiPeta() async {
    final la = _angka(lat.text), lo = _angka(lng.text);
    final awal = la != null && lo != null && dalamKotaBandung(la, lo) ? LatLng(la, lo) : null;
    final hasil = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => PilihLokasiPage(awal: awal, tileProvider: widget.tileProvider)));
    if (hasil != null && mounted) setState(() { lat.text = hasil.latitude.toStringAsFixed(6); lng.text = hasil.longitude.toStringAsFixed(6); });
  }

  Widget errorBox(String? error) => error == null ? const SizedBox.shrink() : Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: context.palet.galatLatar, borderRadius: BorderRadius.circular(9)), child: Text(error, style: TextStyle(color: context.palet.galat, fontSize: 12)));

  Widget pilihan(String judul, Map<String, String> opsi, Set<String> terpilih, bool busy, {String? galat}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(judul, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)), const SizedBox(height: 7),
    Wrap(spacing: 8, runSpacing: 4, children: [for (final e in opsi.entries) FilterChip(label: Text(e.value), selected: terpilih.contains(e.key), onSelected: busy ? null : (v) => setState(() { v ? terpilih.add(e.key) : terpilih.remove(e.key); if (terpilih.isNotEmpty) kategoriKosong = false; }))]),
    if (galat != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(galat, style: TextStyle(color: context.palet.galat, fontSize: 12))),
    const SizedBox(height: 15),
  ]);

  @override Widget build(BuildContext context) => BlocConsumer<AjukanPermintaanCubit, AjukanPermintaanState>(
    listenWhen: (_, s) => s.hasil != null,
    listener: (_, s) => s.hasil == HasilAjukan.terkirim ? _lihatStatus(baruTerkirim: true) : _sudahAda(s.error!, s.kodeAktif),
    builder: (context, state) => _isi(state, state.busy || state.hasil == HasilAjukan.terkirim),
  );

  Widget _isi(AjukanPermintaanState state, bool busy) => Scaffold(
    appBar: AppBar(title: const Text('Ajukan Permintaan Bantuan')),
    body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const InfoTile(Icons.sos, 'Bantuan banjir', 'Isi data selengkapnya agar relawan terdekat dapat segera menjangkau Anda.'), const SizedBox(height: 18),
      errorBox(state.error),
      Field(key: const Key('jumlah'), label: 'Jumlah orang', hint: 'Contoh: 4', icon: Icons.groups_outlined, controller: jumlah, keyboard: TextInputType.number, validator: _jumlah),
      pilihan('Kategori bantuan (pilih minimal satu)', kategoriBantuan, kategori, busy, galat: kategoriKosong ? 'Pilih minimal satu kategori bantuan.' : null),
      pilihan('Kondisi rentan (opsional)', kondisiRentan, rentan, busy),
      Field(key: const Key('kecamatan'), label: 'Kecamatan', hint: 'Contoh: Bandung Kulon', icon: Icons.map_outlined, controller: kecamatan, validator: _wajib),
      Field(key: const Key('kelurahan'), label: 'Kelurahan (opsional)', hint: 'Contoh: Caringin', icon: Icons.location_city_outlined, controller: kelurahan),
      Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton.icon(onPressed: busy ? null : pilihDiPeta, icon: const Icon(Icons.map_outlined, size: 19), label: const Text('Pilih di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)))),
      TombolLokasiSaya(service: widget.lokasi, onLokasi: (la, lo) => setState(() { lat.text = la.toStringAsFixed(6); lng.text = lo.toStringAsFixed(6); })),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Field(key: const Key('lat'), label: 'Latitude', hint: '-6.9175', icon: Icons.my_location, controller: lat, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true), validator: _koordinat)), const SizedBox(width: 10),
        Expanded(child: Field(key: const Key('lng'), label: 'Longitude', hint: '107.6191', icon: Icons.place_outlined, controller: lng, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true), validator: _koordinat)),
      ]),
      Padding(padding: EdgeInsets.only(bottom: 15), child: Text('Nilai awal adalah titik tengah Kota Bandung. Ubah sesuai lokasi Anda.', style: TextStyle(color: context.palet.redup, fontSize: 11))),
      Field(key: const Key('deskripsi'), label: 'Deskripsi (opsional)', hint: 'Kondisi di lokasi, patokan, dll.', icon: Icons.notes_outlined, controller: deskripsi),
      const SizedBox(height: 4),
      FilledButton(onPressed: busy ? null : submit, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Kirim Permintaan')),
    ])))),
  );
}
