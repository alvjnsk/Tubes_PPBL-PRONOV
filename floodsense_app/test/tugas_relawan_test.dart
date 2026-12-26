import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap;
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/lokasi_service.dart';
import 'package:floodsense_app/modules/assistance/peta_bantuan.dart' show PilihLokasiPage;
import 'package:floodsense_app/modules/assistance/tugas_relawan_page.dart';
import 'package:floodsense_app/modules/assistance/volunteer_home.dart';
import 'lokasi_tiruan.dart';
import 'peta_test.dart' show TileTiruan;

class FakeApi extends Api {
  final List<String> panggilan = [];
  final List<Map<String, dynamic>?> bodies = [];
  Object Function(String metode, String path, Map<String, dynamic>? body)? handler;
  Future<Map<String, dynamic>> _jalan(String metode, String path, Map<String, dynamic>? body) async {
    panggilan.add('$metode $path');
    bodies.add(body);
    final r = handler!(metode, path, body);
    if (r is ApiException) throw r;
    return r as Map<String, dynamic>;
  }
  @override Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) => _jalan(body == null ? 'GET' : 'POST', path, body);
  @override Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) => _jalan('PUT', path, body);
}

Map<String, dynamic> ket(String status, {double? lat, double? lng}) => {'success': true, 'data': {'status_ketersediaan': status, 'latitude_terkini': lat, 'longitude_terkini': lng}};

Map<String, dynamic> tugas(int id, String kode, String statusTugas, String statusBantuan) => {
      'id_penugasan': id, 'status_penugasan': statusTugas, 'jarak_km': 1.5, 'skor_kecocokan': 80.0, 'waktu_ditugaskan': '2026-12-15T10:00:00+07:00',
      'permintaan': {
        'kode_permintaan': kode, 'status_bantuan': statusBantuan, 'tingkat_prioritas': 'Darurat', 'skor_prioritas': 77, 'kategori_bantuan': ['evakuasi', 'obat'],
        'jumlah_orang': 4, 'kondisi_rentan': ['lansia'], 'ketinggian_air': 85, 'kecamatan': 'Bandung Kulon', 'kelurahan': 'Caringin', 'latitude': -6.9, 'longitude': 107.6,
      },
    };

Map<String, dynamic> daftar(List<Map<String, dynamic>> d) => {'success': true, 'data': d};
Map<String, dynamic> ok() => {'success': true, 'data': {}};

/// Handler dasar: GET dari peta, simpan lokasi (PUT) lewat [simpan], aksi POST lewat [aksi].
Object Function(String, String, Map<String, dynamic>?) dasar({required Object Function() k, required Object Function() d, Object Function(String, String)? aksi, Object Function(Map<String, dynamic>? body)? simpan}) =>
    (m, p, b) => p == '/relawan/ketersediaan' && m == 'GET' ? k() : p == '/relawan/ketersediaan' && m == 'PUT' ? (simpan?.call(b) ?? ket('Tersedia')) : p == '/penugasan' ? d() : p == '/relawan/profil' && m == 'GET' ? ok() : (aksi?.call(m, p) ?? ok());

/// Halaman dengan GPS dan tile tiruan; lokasi bawaan berhasil di (-6.95, 107.65).
Widget halaman(FakeApi api, {LokasiService? lokasi, DateTime Function()? jam}) => TugasRelawanPage(api: api, lokasi: lokasi ?? LokasiTiruan.sukses(), tileProvider: TileTiruan(), sekarang: jam);

Future<void> tampil(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  await t.pumpAndSettle();
}

Finder dalam(int id, String teks) => find.descendant(of: find.byKey(Key('tugas-$id')), matching: find.text(teks));

void main() {
  testWidgets('beranda relawan: tombol Tugas Relawan membuka layar', (t) async {
    // VolunteerHome tidak menerima tile tiruan; di tes, tile OSM selalu gagal dan dilaporkan sebagai galat.
    final semula = FlutterError.onError;
    FlutterError.onError = (d) { if (!'${d.exception}'.contains('tile.openstreetmap.org')) semula?.call(d); };
    addTearDown(() => FlutterError.onError = semula);
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, VolunteerHome(user: const {'name': 'R', 'role': 'relawan'}, onLogout: () async {}, api: api));
    await t.tap(find.text('Tugas Relawan'));
    // Tile OSM yang gagal terus meminta frame, jadi pumpAndSettle tidak pernah selesai di sini.
    for (var i = 0; i < 5; i++) { await t.pump(const Duration(milliseconds: 300)); }
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  final jam0905 = DateTime(2026, 12, 24, 9, 5);
  Finder tombol(String teks) => find.ancestor(of: find.text(teks), matching: find.bySubtype<ButtonStyleButton>());
  List<String> puts(FakeApi api) => api.panggilan.where((e) => e.startsWith('PUT')).toList();
  Map<String, dynamic>? putTerakhir(FakeApi api) => api.bodies[api.panggilan.lastIndexOf('PUT /relawan/ketersediaan')];

  testWidgets('kartu Lokasi saya: peta kecil, teks bantuan, tanpa koordinat dan tombol lama', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api, jam: () => jam0905));
    expect(find.text('Lokasi saya'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Lokasi dipakai untuk mencocokkan Anda dengan permintaan terdekat.'), findsOneWidget);
    expect(find.text('Perbarui lokasi'), findsOneWidget);
    for (final lama in ['Gunakan lokasi saya', 'Simpan lokasi', 'Latitude', 'Longitude']) { expect(find.text(lama), findsNothing); }
    expect(find.byType(TextFormField), findsNothing);
    expect(find.textContaining('-6.95'), findsNothing);
    expect(find.textContaining('107.65'), findsNothing);
    expect(find.text('Pilih di peta'), findsNothing); // hanya muncul jika GPS gagal
  });

  testWidgets('dibuka saat Tersedia: GPS diambil dan disimpan otomatis, jam tampil', (t) async {
    final lokasi = LokasiTiruan.sukses(-6.95, 107.65);
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api, lokasi: lokasi, jam: () => jam0905));
    expect(lokasi.dipanggil, 1);
    expect(puts(api), ['PUT /relawan/ketersediaan']);
    expect(putTerakhir(api), {'status_ketersediaan': 'Tersedia', 'latitude_terkini': -6.95, 'longitude_terkini': 107.65});
    expect(find.text('Lokasi diperbarui pukul 09.05'), findsOneWidget);
    // Muat ulang tidak mengulang pengambilan lokasi otomatis.
    await t.tap(find.byTooltip('Muat ulang'));
    await t.pumpAndSettle();
    expect(lokasi.dipanggil, 1);
    expect(puts(api).length, 1);
  });

  testWidgets('dibuka saat Tidak Tersedia: lokasi disimpan sebagai Tersedia', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tidak Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api));
    expect(putTerakhir(api)!['status_ketersediaan'], 'Tersedia');
  });

  testWidgets('dibuka saat Bertugas: tidak ada GPS dan tidak ada simpan otomatis; peta dan penjelasan tampil', (t) async {
    final lokasi = LokasiTiruan.sukses();
    final api = FakeApi()..handler = dasar(k: () => ket('Bertugas', lat: -6.93, lng: 107.64), d: () => daftar([]));
    await tampil(t, halaman(api, lokasi: lokasi));
    expect(lokasi.dipanggil, 0);
    expect(puts(api), isEmpty);
    expect(find.textContaining('sedang bertugas, jadi'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget); // lokasi terakhir dari server
    expect(find.text('Perbarui lokasi'), findsNothing);
    expect(find.text('Pilih di peta'), findsNothing);
    expect(find.textContaining('Lokasi diperbarui pukul'), findsNothing);
  });

  testWidgets('Bertugas tanpa lokasi tersimpan: tanpa peta', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Bertugas'), d: () => daftar([]));
    await tampil(t, halaman(api));
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.textContaining('sedang bertugas, jadi'), findsOneWidget);
  });

  testWidgets('Perbarui lokasi: loading selama proses lalu simpan titik baru', (t) async {
    var jam = jam0905;
    final kedua = Completer<LokasiHasil>();
    var n = 0;
    final lokasi = LokasiTiruan(() { n++; return n == 1 ? Future.value(const LokasiHasil.sukses(-6.95, 107.65)) : kedua.future; });
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api, lokasi: lokasi, jam: () => jam));
    expect(find.text('Lokasi diperbarui pukul 09.05'), findsOneWidget);

    await t.tap(find.text('Perbarui lokasi'));
    await t.pump();
    expect(find.text('Mengambil lokasi...'), findsOneWidget);
    expect(t.widget<ButtonStyleButton>(tombol('Perbarui lokasi')).onPressed, isNull);
    await t.tap(find.text('Perbarui lokasi'), warnIfMissed: false);
    await t.pump();
    expect(lokasi.dipanggil, 2);

    jam = DateTime(2026, 12, 24, 9, 20);
    kedua.complete(const LokasiHasil.sukses(-6.96, 107.66));
    await t.pumpAndSettle();
    expect(putTerakhir(api), {'status_ketersediaan': 'Tersedia', 'latitude_terkini': -6.96, 'longitude_terkini': 107.66});
    expect(puts(api).length, 2);
    expect(find.text('Lokasi diperbarui pukul 09.20'), findsOneWidget);
    expect(find.text('Mengambil lokasi...'), findsNothing);
    expect(t.widget<ButtonStyleButton>(tombol('Perbarui lokasi')).onPressed, isNotNull);
  });

  testWidgets('izin ditolak: pesan jelas, tidak disimpan; Pilih di peta menyimpan titik pilihan', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api, lokasi: LokasiTiruan.gagal(LokasiGalat.izinDitolak), jam: () => jam0905));
    expect(find.textContaining('Izin lokasi ditolak.'), findsOneWidget);
    expect(find.textContaining('pilih lokasi di peta'), findsOneWidget);
    expect(puts(api), isEmpty);
    expect(find.textContaining('Lokasi diperbarui pukul'), findsNothing);

    await t.tap(find.text('Pilih di peta'));
    await t.pumpAndSettle();
    expect(find.text('Pilih di Peta'), findsOneWidget);
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pakai lokasi ini')).onPressed, isNull); // belum ada titik
    await t.tapAt(t.getCenter(find.descendant(of: find.byType(PilihLokasiPage), matching: find.byType(FlutterMap))));
    await t.pump(const Duration(milliseconds: 400)); // flutter_map menunggu jeda double-tap
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Pakai lokasi ini'));
    await t.pumpAndSettle();

    final body = putTerakhir(api)!;
    expect(body['status_ketersediaan'], 'Tersedia');
    expect(body['latitude_terkini'] as double, closeTo(-6.9175, 0.01));
    expect(body['longitude_terkini'] as double, closeTo(107.6191, 0.01));
    expect(find.text('Lokasi diperbarui pukul 09.05'), findsOneWidget);
    expect(find.textContaining('Izin lokasi ditolak.'), findsNothing);
    expect(find.text('Pilih di peta'), findsNothing);
  });

  for (final e in {LokasiGalat.izinDitolakPermanen: 'ditolak permanen', LokasiGalat.layananMati: 'GPS mati', LokasiGalat.waktuHabis: 'tepat waktu', LokasiGalat.tidakDiketahui: 'Tidak dapat mengambil lokasi'}.entries) {
    testWidgets('GPS gagal (${e.key.name}): pesan khusus, tidak disimpan, Pilih di peta tersedia', (t) async {
      final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
      await tampil(t, halaman(api, lokasi: LokasiTiruan.gagal(e.key)));
      expect(find.textContaining(e.value), findsOneWidget);
      expect(puts(api), isEmpty);
      expect(find.text('Pilih di peta'), findsOneWidget);
    });
  }

  testWidgets('lokasi GPS di luar Kota Bandung tidak disimpan; Pilih di peta tersedia', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api, lokasi: LokasiTiruan.sukses(-6.2, 106.8)));
    expect(find.textContaining('di luar Kota Bandung'), findsOneWidget);
    expect(puts(api), isEmpty);
    expect(find.text('Pilih di peta'), findsOneWidget);
  });

  testWidgets('error API saat menyimpan tampil di kartu dan Perbarui lokasi bisa diulang', (t) async {
    var gagal = true;
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]), simpan: (b) => gagal ? const ApiException('Lokasi di luar Kota Bandung.', 422) : ket('Tersedia'));
    await tampil(t, halaman(api, jam: () => jam0905));
    expect(find.text('Lokasi di luar Kota Bandung.'), findsOneWidget);
    expect(find.textContaining('Lokasi diperbarui pukul'), findsNothing);
    expect(t.widget<ButtonStyleButton>(tombol('Perbarui lokasi')).onPressed, isNotNull);
    gagal = false;
    await t.tap(find.text('Perbarui lokasi'));
    await t.pumpAndSettle();
    expect(find.text('Lokasi di luar Kota Bandung.'), findsNothing);
    expect(find.text('Lokasi diperbarui pukul 09.05'), findsOneWidget);
  });

  testWidgets('409 saat menyimpan: pesan API tampil, status dimuat ulang dan terkunci', (t) async {
    var status = 'Tersedia';
    final api = FakeApi()..handler = dasar(k: () => ket(status), d: () => daftar([]), simpan: (b) { status = 'Bertugas'; return const ApiException('Relawan sedang bertugas.', 409); });
    await tampil(t, halaman(api));
    expect(find.textContaining('Relawan sedang bertugas.'), findsOneWidget);
    expect(find.text('Perbarui lokasi'), findsNothing);
    expect(find.textContaining('sedang bertugas, jadi'), findsOneWidget);
  });

  testWidgets('daftar penugasan tampil dengan aksi sesuai status', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([
      tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima'),
      tugas(2, 'FS-2612-0002', 'Diterima', 'Relawan Ditemukan'),
      tugas(3, 'FS-2612-0003', 'Diterima', 'Dalam Perjalanan'),
    ]));
    await tampil(t, halaman(api));
    expect(find.text('Darurat · skor 77'), findsNWidgets(3));
    expect(find.text('Jarak 1,5 km'), findsNWidgets(3));
    expect(find.text('Evakuasi, Obat-obatan'), findsNWidgets(3));
    expect(find.text('Rentan: Lansia'), findsNWidgets(3));
    expect(find.text('Caringin, Bandung Kulon'), findsNWidgets(3));
    expect(dalam(1, 'Terima'), findsOneWidget);
    expect(dalam(1, 'Tolak'), findsOneWidget);
    expect(dalam(1, 'Berangkat'), findsNothing);
    expect(dalam(2, 'Berangkat'), findsOneWidget);
    expect(dalam(2, 'Terima'), findsNothing);
    expect(dalam(3, 'Selesai'), findsOneWidget);
    expect(dalam(3, 'Berangkat'), findsNothing);
  });

  testWidgets('daftar kosong', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, halaman(api));
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  testWidgets('error daftar lalu coba lagi', (t) async {
    var gagal = true;
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => gagal ? const ApiException('Tidak dapat terhubung ke server.') : daftar([tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima')]));
    await tampil(t, halaman(api));
    expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
    gagal = false;
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();
    expect(find.text('FS-2612-0001'), findsOneWidget);
  });

  testWidgets('terima: POST lalu daftar dimuat ulang dan snackbar', (t) async {
    var diterima = false;
    final api = FakeApi()..handler = dasar(
      k: () => ket('Tersedia'),
      d: () => daftar([tugas(1, 'FS-2612-0001', diterima ? 'Diterima' : 'Menunggu Respons', diterima ? 'Relawan Ditemukan' : 'Permintaan Diterima')]),
      aksi: (m, p) { diterima = true; return ok(); });
    await tampil(t, halaman(api));
    await t.tap(dalam(1, 'Terima'));
    await t.pumpAndSettle();
    expect(api.panggilan, contains('POST /penugasan/1/terima'));
    expect(find.textContaining('Penugasan FS-2612-0001 diterima.'), findsOneWidget);
    expect(dalam(1, 'Berangkat'), findsOneWidget);
  });

  testWidgets('tolak meminta konfirmasi; batal tidak mengirim, ya mengirim', (t) async {
    var ditolak = false;
    final api = FakeApi()..handler = dasar(
      k: () => ket('Tersedia'),
      d: () => daftar(ditolak ? [] : [tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima')]),
      aksi: (m, p) { ditolak = true; return ok(); });
    await tampil(t, halaman(api));
    await t.tap(dalam(1, 'Tolak'));
    await t.pumpAndSettle();
    expect(find.text('Tolak penugasan?'), findsOneWidget);
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(api.panggilan.where((e) => e.startsWith('POST')), isEmpty);
    await t.tap(dalam(1, 'Tolak'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ya, tolak'));
    await t.pumpAndSettle();
    expect(api.panggilan, contains('POST /penugasan/1/tolak'));
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  testWidgets('berangkat lalu selesai', (t) async {
    var tahap = 0;
    final api = FakeApi()..handler = dasar(
      k: () => ket(tahap == 2 ? 'Tersedia' : 'Bertugas'),
      d: () => daftar(tahap == 2 ? [] : [tugas(1, 'FS-2612-0001', 'Diterima', tahap == 0 ? 'Relawan Ditemukan' : 'Dalam Perjalanan')]),
      aksi: (m, p) { tahap++; return ok(); });
    await tampil(t, halaman(api));
    await t.tap(dalam(1, 'Berangkat'));
    await t.pumpAndSettle();
    expect(api.panggilan, contains('POST /penugasan/1/berangkat'));
    await t.tap(dalam(1, 'Selesai'));
    await t.pumpAndSettle();
    expect(api.panggilan, contains('POST /penugasan/1/selesai'));
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  testWidgets('409 pada aksi: pesan lalu daftar dimuat ulang', (t) async {
    var basi = true;
    final api = FakeApi()..handler = dasar(
      k: () => ket('Tersedia'),
      d: () => daftar(basi ? [tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima')] : []),
      aksi: (m, p) { basi = false; return const ApiException('Penugasan tidak dapat diterima.', 409); });
    await tampil(t, halaman(api));
    await t.tap(dalam(1, 'Terima'));
    await t.pumpAndSettle();
    expect(find.textContaining('Penugasan tidak dapat diterima.'), findsOneWidget);
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });
}
