import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme.dart';
import 'lokasi_service.dart';
import 'tampilan_bantuan.dart';

const pusatBandung = LatLng(kotaBandungLat, kotaBandungLng);
const _applicationId = 'id.floodsense.floodsense_app';

/// Batas gerak peta: kotak Kota Bandung ditambah margin kecil.
final _batasGerak = LatLngBounds(LatLng(batasLatMin - 0.05, batasLngMin - 0.05), LatLng(batasLatMax + 0.05, batasLngMax + 0.05));

/// Satu titik di peta (permintaan atau posisi relawan).
class TitikPeta {
  final LatLng posisi;
  final String label;
  final Color warna;
  final IconData ikon;
  const TitikPeta(this.posisi, this.label, this.warna, {this.ikon = Icons.location_on});
}

/// Membaca latitude/longitude dari peta JSON API; null jika tidak ada atau bukan angka.
LatLng? titikDari(Object? lat, Object? lng) {
  final a = lat is num ? lat.toDouble() : double.tryParse('$lat'), b = lng is num ? lng.toDouble() : double.tryParse('$lng');
  return a == null || b == null ? null : LatLng(a, b);
}

/// Peta OpenStreetMap. Jika tile tidak terjangkau, latar tetap netral dan muncul pesan singkat.
class PetaBantuan extends StatefulWidget {
  final List<TitikPeta> titik;
  final LatLng? pusat;
  final double zoom;
  final void Function(LatLng)? onTap;
  final TileProvider? tileProvider; // tiruan di tes; bawaan: jaringan
  const PetaBantuan({super.key, this.titik = const [], this.pusat, this.zoom = 12.5, this.onTap, this.tileProvider});
  @override State<PetaBantuan> createState() => _PetaBantuanState();
}

class _PetaBantuanState extends State<PetaBantuan> {
  bool gagal = false;

  void _tileGagal(TileImage tile, Object error, StackTrace? st) {
    if (gagal) return;
    SchedulerBinding.instance.addPostFrameCallback((_) { if (mounted && !gagal) setState(() => gagal = true); });
  }

  @override Widget build(BuildContext context) {
    final fit = widget.titik.length > 1 ? CameraFit.coordinates(coordinates: [for (final t in widget.titik) t.posisi], padding: const EdgeInsets.all(70), maxZoom: 15) : null;
    return Stack(children: [
      FlutterMap(
        options: MapOptions(
          initialCenter: widget.pusat ?? (widget.titik.length == 1 ? widget.titik.first.posisi : pusatBandung),
          initialZoom: widget.titik.length == 1 && widget.pusat == null ? 15 : widget.zoom,
          initialCameraFit: fit,
          minZoom: 10, maxZoom: 18,
          cameraConstraint: CameraConstraint.containCenter(bounds: _batasGerak),
          backgroundColor: pale,
          onTap: widget.onTap == null ? null : (_, p) => widget.onTap!(p),
        ),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: _applicationId, tileProvider: widget.tileProvider, errorTileCallback: _tileGagal),
          MarkerLayer(markers: [for (final t in widget.titik) pin(t)]),
          const SimpleAttributionWidget(source: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 11))),
        ],
      ),
      if (gagal) Positioned(top: 12, left: 12, right: 12, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFFE9E9), borderRadius: BorderRadius.circular(9)), child: const Text('Peta tidak dapat dimuat. Periksa koneksi internet. Titik dan koordinat tetap bisa dipakai.', style: TextStyle(color: Color(0xFF9C2424), fontSize: 12)))),
    ]);
  }

  static Marker pin(TitikPeta t) => Marker(point: t.posisi, width: 44, height: 44, alignment: Alignment.topCenter, child: Icon(t.ikon, color: t.warna, size: 44, semanticLabel: t.label));
}

/// Layar penuh untuk memilih titik lokasi. Hasil: LatLng lewat Navigator.pop.
class PilihLokasiPage extends StatefulWidget {
  final LatLng? awal;
  final TileProvider? tileProvider;
  const PilihLokasiPage({super.key, this.awal, this.tileProvider});
  @override State<PilihLokasiPage> createState() => _PilihLokasiPageState();
}

class _PilihLokasiPageState extends State<PilihLokasiPage> {
  LatLng? titik;
  @override void initState() { super.initState(); titik = widget.awal; }

  void pilih(LatLng p) {
    if (!dalamKotaBandung(p.latitude, p.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titik di luar batas Kota Bandung. Pilih titik di dalam kota.')));
      return;
    }
    setState(() => titik = p);
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pilih di Peta'), backgroundColor: bg),
    body: Column(children: [
      Expanded(child: PetaBantuan(
        titik: [if (titik != null) TitikPeta(titik!, 'Lokasi dipilih', const Color(0xFFD32F2F))],
        pusat: titik ?? pusatBandung, zoom: titik == null ? 12.5 : 15, onTap: pilih, tileProvider: widget.tileProvider,
      )),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(titik == null ? 'Ketuk peta untuk menaruh pin. Ketuk lagi untuk memindahkannya.' : '${titik!.latitude.toStringAsFixed(6)}, ${titik!.longitude.toStringAsFixed(6)}', textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 10),
        FilledButton(onPressed: titik == null ? null : () => Navigator.pop(context, titik), child: const Text('Pakai lokasi ini')),
      ]))),
    ]),
  );
}

/// Layar penuh berisi marker lokasi permintaan (dan posisi relawan bila ada).
class PetaPermintaanPage extends StatelessWidget {
  final List<TitikPeta> titik;
  final TileProvider? tileProvider;
  const PetaPermintaanPage({super.key, required this.titik, this.tileProvider});

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lokasi di Peta'), backgroundColor: bg),
    body: Column(children: [
      Expanded(child: PetaBantuan(titik: titik, tileProvider: tileProvider)),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final t in titik) Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [Icon(t.ikon, color: t.warna, size: 20), const SizedBox(width: 8), Expanded(child: Text(t.label, style: const TextStyle(fontSize: 13)))])),
      ]))),
    ]),
  );
}
