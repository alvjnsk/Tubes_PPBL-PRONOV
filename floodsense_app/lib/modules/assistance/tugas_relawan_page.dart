import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show TileProvider;
import 'package:latlong2/latlong.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import 'lengkapi_profil_page.dart';
import 'lokasi_service.dart';
import 'peta_bantuan.dart';
import 'tampilan_bantuan.dart';

class TugasRelawanPage extends StatefulWidget {
  final Api api;
  final LokasiService lokasi;
  final TileProvider? tileProvider;
  const TugasRelawanPage({super.key, required this.api, LokasiService? lokasi, this.tileProvider}) : lokasi = lokasi ?? const LokasiService();
  @override State<TugasRelawanPage> createState() => _TugasRelawanPageState();
}

class _TugasRelawanPageState extends State<TugasRelawanPage> {
  final form = GlobalKey<FormState>();
  final lat = TextEditingController(text: '$kotaBandungLat'), lng = TextEditingController(text: '$kotaBandungLng');
  Map<String, dynamic>? ketersediaan;
  List<Map<String, dynamic>> tugas = [];
  String? errorKet, errorDaftar;
  bool loading = true, ubahBusy = false, lokasiTerisi = false, profilBelumLengkap = false;
  final proses = <int>{};

  @override void initState() { super.initState(); muat(); }
  @override void dispose() { lat.dispose(); lng.dispose(); super.dispose(); }

  String _pesan(ApiException e) => switch (e.status) { 401 => 'Sesi berakhir. Silakan masuk lagi.', 403 when e.message.isEmpty => 'Akun ini tidak memiliki akses relawan.', _ => e.message };
  void _info(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  List<Map<String, dynamic>> _baca(Object? d) => [for (final e in (d as List? ?? const [])) Map<String, dynamic>.from(e as Map)];

  /// Memuat kartu ketersediaan dan daftar penugasan; kegagalan salah satunya tidak membatalkan yang lain.
  Future<void> muat() async {
    String? eKet, eDaftar;
    Map<String, dynamic>? ket = ketersediaan;
    var daftar = tugas;
    try {
      final r = await widget.api.request('/relawan/ketersediaan');
      ket = r['data'] is Map ? Map<String, dynamic>.from(r['data'] as Map) : null;
    } on ApiException catch (e) { eKet = _pesan(e); }
    try { daftar = _baca((await widget.api.request('/penugasan'))['data']); } on ApiException catch (e) { eDaftar = _pesan(e); }
    // Gagal memuat profil tidak menghalangi layar; peringatan memakai nilai terakhir.
    var belumLengkap = profilBelumLengkap;
    try {
      final data = (await widget.api.request('/relawan/profil'))['data'];
      belumLengkap = data is Map && data['profil_lengkap'] == false;
    } on ApiException { /* error server sudah tampil di kartu lain */ }
    if (!mounted) return;
    setState(() {
      profilBelumLengkap = belumLengkap;
      ketersediaan = ket; tugas = daftar; errorKet = eKet; errorDaftar = eDaftar; loading = false;
      // Kolom lokasi diisi dari lokasi terakhir di server hanya sekali, supaya isian pengguna tidak tertimpa.
      if (!lokasiTerisi && ket != null && ket['latitude_terkini'] is num && ket['longitude_terkini'] is num) {
        lat.text = '${ket['latitude_terkini']}'; lng.text = '${ket['longitude_terkini']}'; lokasiTerisi = true;
      }
    });
  }

  double? _angka(String v) => double.tryParse(v.trim().replaceAll(',', '.'));
  String? _cekLat(String? v) { final n = _angka(v ?? ''); return n == null ? 'Isi dengan angka' : (n < batasLatMin || n > batasLatMax) ? 'Lokasi di luar Kota Bandung.' : null; }
  String? _cekLng(String? v) { final n = _angka(v ?? ''); return n == null ? 'Isi dengan angka' : (n < batasLngMin || n > batasLngMax) ? 'Lokasi di luar Kota Bandung.' : null; }

  Future<void> ubah(String status) async {
    if (ubahBusy) return;
    final tersedia = status == 'Tersedia';
    if (tersedia && !form.currentState!.validate()) return;
    setState(() => ubahBusy = true);
    try {
      await widget.api.put('/relawan/ketersediaan', {'status_ketersediaan': status, if (tersedia) 'latitude_terkini': _angka(lat.text), if (tersedia) 'longitude_terkini': _angka(lng.text)});
      if (!mounted) return;
      _info('Ketersediaan diperbarui: $status.');
      await muat();
    } on ApiException catch (e) {
      if (!mounted) return;
      _info(e.status == 409 ? '${e.message} Muat ulang untuk melihat status terbaru.' : _pesan(e));
      if (e.status == 409) await muat();
    }
    if (mounted) setState(() => ubahBusy = false);
  }

  Future<void> aksi(Map<String, dynamic> t, String path, String sukses) async {
    final id = (t['id_penugasan'] as num).toInt();
    if (proses.contains(id)) return;
    setState(() => proses.add(id));
    try {
      await widget.api.request('/penugasan/$id/$path', body: {});
      if (!mounted) return;
      _info(sukses);
    } on ApiException catch (e) {
      if (!mounted) return;
      _info(e.status == 409 ? '${e.message} Daftar dimuat ulang.' : e.status == 404 ? 'Penugasan tidak ditemukan. Daftar dimuat ulang.' : _pesan(e));
    }
    await muat();
    if (mounted) setState(() => proses.remove(id));
  }

  Future<void> tolak(Map<String, dynamic> t) async {
    final kode = (t['permintaan'] as Map)['kode_permintaan'];
    final ya = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Tolak penugasan?'),
      content: Text('Tawaran $kode akan diteruskan ke relawan lain dan tidak bisa dibatalkan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Ya, tolak'))],
    ));
    if (ya == true && mounted) await aksi(t, 'tolak', 'Penugasan $kode ditolak.');
  }

  Future<void> bukaProfil() async {
    final tersimpan = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => LengkapiProfilPage(api: widget.api)));
    if (tersimpan == true && mounted) await muat();
  }

  Widget kartuProfil() => Container(key: const Key('peringatan-profil'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const BarisIkon(Icons.warning_amber_outlined, 'Profil belum lengkap, Anda belum bisa menerima tawaran tugas'),
    const SizedBox(height: 6),
    FilledButton(onPressed: bukaProfil, child: const Text('Lengkapi Profil')),
  ]));

  Widget kartuKetersediaan() {
    final status = ketersediaan?['status_ketersediaan']?.toString();
    final bertugas = status == 'Bertugas';
    final warna = switch (status) { 'Tersedia' => const Color(0xFF388E3C), 'Bertugas' => const Color(0xFFF57C00), _ => const Color(0xFF66677C) };
    return Container(margin: const EdgeInsets.only(bottom: 18), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Expanded(child: Text('Ketersediaan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), if (status != null) Lencana(status, warna)]),
      const SizedBox(height: 10),
      if (errorKet != null) Text(errorKet!, style: const TextStyle(color: Color(0xFF9C2424), fontSize: 12))
      else if (bertugas) const Text('Anda sedang bertugas, jadi status tidak bisa diubah. Status kembali Tersedia otomatis setelah tugas selesai.', style: TextStyle(color: muted, fontSize: 12))
      else ...[
        TombolLokasiSaya(service: widget.lokasi, onLokasi: (la, lo) => setState(() { lat.text = la.toStringAsFixed(6); lng.text = lo.toStringAsFixed(6); })),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Field(key: const Key('lat'), label: 'Latitude', hint: '-6.9175', icon: Icons.my_location, controller: lat, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true), validator: _cekLat)), const SizedBox(width: 10),
          Expanded(child: Field(key: const Key('lng'), label: 'Longitude', hint: '107.6191', icon: Icons.place_outlined, controller: lng, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true), validator: _cekLng)),
        ]),
        const Text('Lokasi dipakai untuk mencocokkan Anda dengan permintaan terdekat.', style: TextStyle(color: muted, fontSize: 11)), const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: ubahBusy ? null : () => ubah('Tidak Tersedia'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), child: const Text('Tidak Tersedia'))), const SizedBox(width: 12),
          Expanded(child: FilledButton(onPressed: ubahBusy ? null : () => ubah('Tersedia'), child: ubahBusy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Tersedia'))),
        ]),
      ],
    ])));
  }

  void lihatPeta(LatLng lokasi, String kode, String? tingkat) {
    final posisi = titikDari(ketersediaan?['latitude_terkini'], ketersediaan?['longitude_terkini']);
    Navigator.push(context, MaterialPageRoute(builder: (_) => PetaPermintaanPage(tileProvider: widget.tileProvider, titik: [
      TitikPeta(lokasi, '$kode · ${tingkat ?? '-'}', warnaTingkat(tingkat)),
      if (posisi != null) TitikPeta(posisi, 'Posisi Anda', blue, ikon: Icons.person_pin_circle),
    ])));
  }

  Widget kartuTugas(Map<String, dynamic> t) {
    final id = (t['id_penugasan'] as num).toInt(), sibuk = proses.contains(id);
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
        Expanded(child: OutlinedButton(onPressed: sibuk ? null : () => tolak(t), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: const Color(0xFF9C2424)), child: const Text('Tolak'))), const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: sibuk ? null : () => aksi(t, 'terima', 'Penugasan $kode diterima.'), child: sibuk ? spin() : const Text('Terima'))),
      ]);
    } else if (statusTugas == 'Diterima' && statusBantuan == 'Relawan Ditemukan') {
      tombol = FilledButton(onPressed: sibuk ? null : () => aksi(t, 'berangkat', 'Status $kode: dalam perjalanan.'), child: sibuk ? spin() : const Text('Berangkat'));
    } else if (statusTugas == 'Diterima' && statusBantuan == 'Dalam Perjalanan') {
      tombol = FilledButton(onPressed: sibuk ? null : () => aksi(t, 'selesai', 'Penugasan $kode selesai.'), child: sibuk ? spin() : const Text('Selesai'));
    }
    return Container(key: Key('tugas-$id'), margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(kode, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: navy))), Lencana('${tingkat ?? '-'} · skor ${p['skor_prioritas']}', warnaTingkat(tingkat))]),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 6, children: [Lencana(statusTugas ?? '-', statusTugas == 'Menunggu Respons' ? const Color(0xFF1976D2) : warnaStatus(statusBantuan)), if (statusTugas == 'Diterima' && statusBantuan != null) Lencana(statusBantuan, warnaStatus(statusBantuan))]),
      const SizedBox(height: 12),
      if (t['jarak_km'] is num) BarisIkon(Icons.near_me_outlined, 'Jarak ${formatJarak(t['jarak_km'] as num)}'),
      BarisIkon(Icons.groups_outlined, '${p['jumlah_orang']} orang'),
      BarisIkon(Icons.inventory_2_outlined, [for (final k in (p['kategori_bantuan'] as List? ?? const [])) labelDari(kategoriBantuan, k)].join(', ')),
      if (rentan.isNotEmpty) BarisIkon(Icons.warning_amber_outlined, 'Rentan: ${rentan.join(', ')}'),
      BarisIkon(Icons.place_outlined, lokasi.isEmpty ? '-' : lokasi),
      if (lokasiPeta != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: OutlinedButton.icon(onPressed: () => lihatPeta(lokasiPeta, kode, tingkat), icon: const Icon(Icons.map_outlined, size: 19), label: const Text('Lihat di peta'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)))),
      if (tombol != null) ...[const SizedBox(height: 10), tombol],
    ]));
  }

  Widget daftar() {
    if (errorDaftar != null) return Padding(padding: const EdgeInsets.only(top: 30), child: Column(children: [const Icon(Icons.cloud_off_outlined, size: 40, color: muted), const SizedBox(height: 12), Text(errorDaftar!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9C2424))), const SizedBox(height: 16), OutlinedButton(onPressed: () { setState(() => loading = true); muat(); }, child: const Text('Coba lagi'))]));
    if (tugas.isEmpty) return const Padding(padding: EdgeInsets.only(top: 30), child: Column(children: [CircleAvatar(radius: 34, backgroundColor: pale, child: Icon(Icons.assignment_outlined, color: blue, size: 32)), SizedBox(height: 16), Text('Belum ada penugasan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)), SizedBox(height: 6), Text('Tawaran tugas akan muncul di sini.', style: TextStyle(color: muted))]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final t in tugas) kartuTugas(t)]);
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tugas Relawan'), backgroundColor: bg, actions: [IconButton(tooltip: 'Profil relawan', icon: const Icon(Icons.person_outline), onPressed: bukaProfil), IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: loading ? null : () { setState(() => loading = true); muat(); })]),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: RefreshIndicator(onRefresh: muat, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(20), children: [
      if (loading) const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator())) else ...[if (profilBelumLengkap) kartuProfil(), kartuKetersediaan(), const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Penugasan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), daftar()],
    ]))))),
  );
}
