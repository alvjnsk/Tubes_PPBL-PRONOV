import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/ajukan_permintaan_page.dart';
import 'package:floodsense_app/modules/assistance/antrean_verifikasi_page.dart';
import 'package:floodsense_app/modules/assistance/tugas_relawan_page.dart';
import 'lokasi_tiruan.dart';

// Tile tiruan: gambar 1x1 dari memori, tanpa jaringan.
final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

class TileTiruan extends TileProvider {
  final Uint8List bytes;
  TileTiruan([Uint8List? b]) : bytes = b ?? _png;
  @override ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(bytes);
}

class FakeApi extends Api {
  final Object Function(String path) handler;
  FakeApi(this.handler);
  @override Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async => handler(path) as Map<String, dynamic>;
}

Future<void> tampil(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(800, 1600);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  await t.pumpAndSettle();
}

String nilai(WidgetTester t, String k) => t.widget<TextFormField>(find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextFormField))).controller!.text;
Map<String, dynamic> kosong() => {'success': true, 'data': null};

Map<String, dynamic> itemAntrean(int id, {double? lat = -6.92, double? lng = 107.62}) => {
      'id_bantuan': id, 'kode_permintaan': 'FS-2612-000$id', 'status_bantuan': 'Menunggu Verifikasi', 'skor_prioritas': 77, 'tingkat_prioritas': 'Darurat',
      'jumlah_orang': 4, 'kategori_bantuan': ['evakuasi'], 'kondisi_rentan': [], 'kecamatan': 'Bandung Kulon', 'kelurahan': 'Caringin',
      'latitude': lat, 'longitude': lng, 'dibuat_pada': '2026-12-15T10:00:00+07:00', 'warga': {'name': 'Siti'},
    };

void main() {
  group('Pilih di peta (form Ajukan Permintaan)', () {
    Widget form() => AjukanPermintaanPage(api: FakeApi((_) => kosong()), tileProvider: TileTiruan());

    testWidgets('tombol membuka layar peta dengan atribusi OSM', (t) async {
      await tampil(t, form());
      await t.ensureVisible(find.text('Pilih di peta'));
      await t.tap(find.text('Pilih di peta'));
      await t.pumpAndSettle();
      expect(find.text('Pilih di Peta'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      // Pin awal diambil dari isian form (titik tengah Bandung), jadi tombol sudah aktif.
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pakai lokasi ini')).onPressed, isNotNull);
    });

    testWidgets('memilih titik mengisi kolom latitude dan longitude', (t) async {
      await tampil(t, form());
      await t.ensureVisible(find.text('Pilih di peta'));
      await t.tap(find.text('Pilih di peta'));
      await t.pumpAndSettle();
      await t.tapAt(t.getCenter(find.byType(FlutterMap)));
      await t.pumpAndSettle();
      await t.tap(find.text('Pakai lokasi ini'));
      await t.pumpAndSettle();
      expect(find.text('Pilih di Peta'), findsNothing);
      expect(double.parse(nilai(t, 'lat')), closeTo(-6.9175, 0.01));
      expect(double.parse(nilai(t, 'lng')), closeTo(107.6191, 0.01));
      expect(nilai(t, 'lat'), isNot('-6.9175')); // sudah diformat 6 desimal dari peta
    });

    testWidgets('titik di luar Kota Bandung ditolak dan kolom tidak berubah', (t) async {
      await tampil(t, form());
      await t.enterText(find.byKey(const Key('lat')), ''); // tanpa pin awal, peta tampil zoom kota
      await t.ensureVisible(find.text('Pilih di peta'));
      await t.tap(find.text('Pilih di peta'));
      await t.pumpAndSettle();
      final atas = t.getTopLeft(find.byType(FlutterMap)) + const Offset(400, 20);
      await t.tapAt(atas);
      await t.pump(const Duration(milliseconds: 400)); // flutter_map menunggu jeda double-tap
      await t.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('di luar batas Kota Bandung'), findsOneWidget);
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pakai lokasi ini')).onPressed, isNull);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(nilai(t, 'lat'), ''); // tetap kosong seperti sebelum membuka peta
      expect(nilai(t, 'lng'), '107.6191');
    });

    testWidgets('tile gagal dimuat: tidak crash, pesan singkat tampil', (t) async {
      await tampil(t, AjukanPermintaanPage(api: FakeApi((_) => kosong()), tileProvider: TileTiruan(Uint8List.fromList([1, 2, 3]))));
      await t.ensureVisible(find.text('Pilih di peta'));
      await t.tap(find.text('Pilih di peta'));
      await t.pumpAndSettle();
      expect(find.textContaining('Peta tidak dapat dimuat'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    });
  });

  group('Lihat di peta (admin)', () {
    testWidgets('tombol hanya ada pada kartu yang punya koordinat dan membuka peta', (t) async {
      final api = FakeApi((_) => {'success': true, 'data': [itemAntrean(1), itemAntrean(2, lat: null, lng: null)], 'meta': {'last_page': 1}});
      await tampil(t, AntreanVerifikasiPage(api: api, tileProvider: TileTiruan()));
      expect(find.text('Lihat di peta'), findsOneWidget);
      await t.tap(find.text('Lihat di peta'));
      await t.pumpAndSettle();
      expect(find.text('Lokasi di Peta'), findsOneWidget);
      expect(find.text('FS-2612-0001 · Darurat'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    });
  });

  group('Lihat di peta (relawan)', () {
    Map<String, dynamic> tugas(Map<String, dynamic> extra) => {
          'id_penugasan': 1, 'status_penugasan': 'Menunggu Respons', 'jarak_km': 1.5,
          'permintaan': {'kode_permintaan': 'FS-2612-0001', 'status_bantuan': 'Permintaan Diterima', 'tingkat_prioritas': 'Tinggi', 'skor_prioritas': 60, 'kategori_bantuan': ['obat'], 'jumlah_orang': 2, 'kondisi_rentan': [], 'kecamatan': 'Coblong', 'kelurahan': null, ...extra},
        };
    FakeApi api(Map<String, dynamic> ket, Map<String, dynamic> extra) => FakeApi((p) => p == '/relawan/ketersediaan' ? {'success': true, 'data': ket} : {'success': true, 'data': [tugas(extra)]});

    testWidgets('peta berisi permintaan dan posisi relawan bila ada', (t) async {
      await tampil(t, TugasRelawanPage(lokasi: LokasiTiruan.gagal(), api: api({'status_ketersediaan': 'Tersedia', 'latitude_terkini': -6.9, 'longitude_terkini': 107.6}, {'latitude': -6.92, 'longitude': 107.63}), tileProvider: TileTiruan()));
      await t.ensureVisible(find.text('Lihat di peta'));
      await t.tap(find.text('Lihat di peta'));
      await t.pumpAndSettle();
      expect(find.text('Lokasi di Peta'), findsOneWidget);
      expect(find.text('FS-2612-0001 · Tinggi'), findsOneWidget);
      expect(find.text('Posisi Anda'), findsOneWidget);
    });

    testWidgets('tanpa posisi relawan hanya ada marker permintaan', (t) async {
      await tampil(t, TugasRelawanPage(lokasi: LokasiTiruan.gagal(), api: api({'status_ketersediaan': 'Tersedia', 'latitude_terkini': null, 'longitude_terkini': null}, {'latitude': -6.92, 'longitude': 107.63}), tileProvider: TileTiruan()));
      await t.ensureVisible(find.text('Lihat di peta'));
      await t.tap(find.text('Lihat di peta'));
      await t.pumpAndSettle();
      expect(find.text('Posisi Anda'), findsNothing);
    });

    testWidgets('tombol disembunyikan bila permintaan tanpa koordinat', (t) async {
      await tampil(t, TugasRelawanPage(lokasi: LokasiTiruan.gagal(), api: api({'status_ketersediaan': 'Tersedia'}, {'latitude': null, 'longitude': null}), tileProvider: TileTiruan()));
      expect(find.text('Lihat di peta'), findsNothing);
    });
  });
}
