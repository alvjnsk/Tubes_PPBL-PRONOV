import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import '../../core/api.dart';
import '../../core/theme.dart';
import 'peta_bantuan.dart';
import 'tampilan_bantuan.dart';

class AntreanVerifikasiPage extends StatefulWidget {
  final Api api;
  final TileProvider? tileProvider;
  const AntreanVerifikasiPage({super.key, required this.api, this.tileProvider});
  @override State<AntreanVerifikasiPage> createState() => _AntreanVerifikasiPageState();
}

class _AntreanVerifikasiPageState extends State<AntreanVerifikasiPage> {
  List<Map<String, dynamic>> items = [];
  final proses = <int>{};
  String? error;
  bool loading = true, memuatLagi = false;
  int halaman = 1, halamanAkhir = 1;

  @override void initState() { super.initState(); muat(); }

  Future<void> muat() async {
    setState(() => error = null);
    try {
      final r = await widget.api.request('/permintaan/antrean');
      if (!mounted) return;
      final meta = r['meta'] is Map ? r['meta'] as Map : const {};
      setState(() { items = _baca(r['data']); halaman = 1; halamanAkhir = (meta['last_page'] as num?)?.toInt() ?? 1; loading = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { error = _pesan(e); loading = false; });
    }
  }

  Future<void> muatBerikut() async {
    setState(() => memuatLagi = true);
    try {
      final r = await widget.api.request('/permintaan/antrean?page=${halaman + 1}');
      if (!mounted) return;
      final ada = items.map((e) => e['id_bantuan']).toSet();
      setState(() { items = [...items, ..._baca(r['data']).where((e) => !ada.contains(e['id_bantuan']))]; halaman++; memuatLagi = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => memuatLagi = false);
      _info(_pesan(e));
    }
  }

  List<Map<String, dynamic>> _baca(Object? d) => [for (final e in (d as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
  String _pesan(ApiException e) => switch (e.status) { 401 => 'Sesi berakhir. Silakan masuk lagi.', 403 => 'Akun ini tidak memiliki akses admin.', _ => e.message };
  void _info(String teks) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  /// Menjalankan aksi pada satu kartu; tombol kartu nonaktif selama request berjalan.
  Future<void> _aksi(Map<String, dynamic> p, String path, Map<String, dynamic> body, String sukses) async {
    final id = (p['id_bantuan'] as num).toInt();
    if (proses.contains(id)) return;
    setState(() => proses.add(id));
    try {
      await widget.api.request('/permintaan/$id/$path', body: body);
      if (!mounted) return;
      setState(() { proses.remove(id); items = items.where((e) => e['id_bantuan'] != p['id_bantuan']).toList(); });
      _info('$sukses ${p['kode_permintaan']}.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => proses.remove(id));
      // Status sudah berubah (diproses admin lain) atau data hilang: tampilkan pesan lalu segarkan daftar.
      if (e.status == 409 || e.status == 404 || e.status == 422) {
        _info(e.status == 422 ? e.message : e.status == 404 ? 'Permintaan tidak ditemukan. Daftar dimuat ulang.' : 'Permintaan ${p['kode_permintaan']} sudah diproses admin lain. Daftar dimuat ulang.');
        await muat();
      } else { _info(_pesan(e)); }
    }
  }

  Future<void> verifikasi(Map<String, dynamic> p) => _aksi(p, 'verifikasi', {}, 'Permintaan diverifikasi:');

  Future<void> tolak(Map<String, dynamic> p) async {
    final alasan = await showDialog<String>(context: context, builder: (_) => _DialogAlasan(kode: '${p['kode_permintaan']}'));
    if (alasan == null || !mounted) return;
    await _aksi(p, 'tolak', {'alasan': alasan}, 'Permintaan ditolak:');
  }

  Widget baris(IconData ikon, String teks) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(ikon, size: 16, color: muted), const SizedBox(width: 8), Expanded(child: Text(teks, style: const TextStyle(fontSize: 13)))]));

  Widget kartu(Map<String, dynamic> p) {
    final id = (p['id_bantuan'] as num).toInt(), sibuk = proses.contains(id);
    final tingkat = p['tingkat_prioritas']?.toString();
    final rentan = [for (final k in (p['kondisi_rentan'] as List? ?? const [])) labelDari(kondisiRentan, k)];
    final lokasi = [p['kelurahan'], p['kecamatan']].where((e) => e != null && '$e'.isNotEmpty).join(', ');
    final lokasiPeta = titikDari(p['latitude'], p['longitude']);
    final nama = (p['warga'] is Map ? (p['warga'] as Map)['name'] : null)?.toString();
    return Container(key: Key('kartu-$id'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('${p['kode_permintaan']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: navy))), Lencana('${tingkat ?? '-'} · skor ${p['skor_prioritas']}', warnaTingkat(tingkat))]),
      const SizedBox(height: 12),
      baris(Icons.groups_outlined, '${p['jumlah_orang']} orang${nama == null ? '' : ' · $nama'}'),
      baris(Icons.inventory_2_outlined, [for (final k in (p['kategori_bantuan'] as List? ?? const [])) labelDari(kategoriBantuan, k)].join(', ')),
      if (rentan.isNotEmpty) baris(Icons.warning_amber_outlined, 'Rentan: ${rentan.join(', ')}'),
      baris(Icons.place_outlined, lokasi.isEmpty ? '-' : lokasi),
      baris(Icons.schedule_outlined, formatWaktu(p['dibuat_pada']?.toString())),
      if (lokasiPeta != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PetaPermintaanPage(tileProvider: widget.tileProvider, titik: [TitikPeta(lokasiPeta, '${p['kode_permintaan']} · ${tingkat ?? '-'}', warnaTingkat(tingkat))]))), icon: const Icon(Icons.map_outlined, size: 19), label: const Text('Lihat di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: sibuk ? null : () => tolak(p), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: const Color(0xFF9C2424)), child: const Text('Tolak'))),
        const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: sibuk ? null : () => verifikasi(p), child: sibuk ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Verifikasi'))),
      ]),
    ]));
  }

  Widget isi() {
    if (loading) return const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator()));
    if (error != null) return Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [const Icon(Icons.cloud_off_outlined, size: 40, color: muted), const SizedBox(height: 12), Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9C2424))), const SizedBox(height: 16), OutlinedButton(onPressed: () { setState(() => loading = true); muat(); }, child: const Text('Coba lagi'))]));
    if (items.isEmpty) return const Padding(padding: EdgeInsets.only(top: 60), child: Column(children: [CircleAvatar(radius: 34, backgroundColor: pale, child: Icon(Icons.task_alt, color: blue, size: 32)), SizedBox(height: 16), Text('Belum ada permintaan menunggu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), SizedBox(height: 6), Text('Semua permintaan sudah diverifikasi.', style: TextStyle(color: muted))]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final p in items) kartu(p),
      if (halaman < halamanAkhir) OutlinedButton(onPressed: memuatLagi ? null : muatBerikut, child: memuatLagi ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Muat berikutnya')),
    ]);
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Antrean Verifikasi'), backgroundColor: bg, actions: [IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: loading ? null : () { setState(() => loading = true); muat(); })]),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: RefreshIndicator(onRefresh: muat, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [isi()]))))),
  );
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
