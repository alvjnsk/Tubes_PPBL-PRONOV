import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/tugas_relawan_page.dart';
import 'package:floodsense_app/modules/assistance/volunteer_home.dart';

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

Map<String, dynamic> ket(String status) => {'success': true, 'data': {'status_ketersediaan': status, 'latitude_terkini': null, 'longitude_terkini': null}};

Map<String, dynamic> tugas(int id, String kode, String statusTugas, String statusBantuan) => {
      'id_penugasan': id, 'status_penugasan': statusTugas, 'jarak_km': 1.5, 'skor_kecocokan': 80.0, 'waktu_ditugaskan': '2026-12-15T10:00:00+07:00',
      'permintaan': {
        'kode_permintaan': kode, 'status_bantuan': statusBantuan, 'tingkat_prioritas': 'Darurat', 'skor_prioritas': 77, 'kategori_bantuan': ['evakuasi', 'obat'],
        'jumlah_orang': 4, 'kondisi_rentan': ['lansia'], 'ketinggian_air': 85, 'kecamatan': 'Bandung Kulon', 'kelurahan': 'Caringin', 'latitude': -6.9, 'longitude': 107.6,
      },
    };

Map<String, dynamic> daftar(List<Map<String, dynamic>> d) => {'success': true, 'data': d};
Map<String, dynamic> ok() => {'success': true, 'data': {}};

/// Handler dasar: GET dari peta, aksi POST/PUT lewat [aksi].
Object Function(String, String, Map<String, dynamic>?) dasar({required Object Function() k, required Object Function() d, Object Function(String, String)? aksi}) =>
    (m, p, b) => p == '/relawan/ketersediaan' && m == 'GET' ? k() : p == '/penugasan' ? d() : p == '/relawan/profil' && m == 'GET' ? ok() : (aksi?.call(m, p) ?? ok());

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
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([]));
    await tampil(t, VolunteerHome(user: const {'name': 'R', 'role': 'relawan'}, onLogout: () async {}, api: api));
    await t.tap(find.text('Tugas Relawan'));
    await t.pumpAndSettle();
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  testWidgets('kartu Lokasi saya: status, lokasi awal Bandung, tanpa tombol ketersediaan', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tidak Tersedia'), d: () => daftar([]));
    await tampil(t, TugasRelawanPage(api: api));
    expect(find.text('Lokasi saya'), findsOneWidget);
    expect(find.text('Lokasi dipakai untuk mencocokkan Anda dengan permintaan terdekat.'), findsOneWidget);
    expect(find.text('Tidak Tersedia'), findsOneWidget); // hanya lencana status
    expect(find.widgetWithText(OutlinedButton, 'Tidak Tersedia'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Tersedia'), findsNothing);
    expect(find.text('Gunakan lokasi saya'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Simpan lokasi'), findsOneWidget);
    String nilai(String k) => t.widget<TextFormField>(find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextFormField))).controller!.text;
    expect(nilai('lat'), '-6.9175');
    expect(nilai('lng'), '107.6191');
  });

  testWidgets('Simpan lokasi: PUT Tersedia dengan koordinat isian lalu muat ulang', (t) async {
    var status = 'Tidak Tersedia';
    final api = FakeApi()..handler = dasar(k: () => ket(status), d: () => daftar([]), aksi: (m, p) { status = 'Tersedia'; return ket('Tersedia'); });
    await tampil(t, TugasRelawanPage(api: api));
    await t.enterText(find.byKey(const Key('lat')), '-6,93');
    await t.enterText(find.byKey(const Key('lng')), '107.65');
    await t.tap(find.text('Simpan lokasi'));
    await t.pumpAndSettle();
    final i = api.panggilan.indexOf('PUT /relawan/ketersediaan');
    expect(i, greaterThan(-1));
    expect(api.bodies[i], {'status_ketersediaan': 'Tersedia', 'latitude_terkini': -6.93, 'longitude_terkini': 107.65});
    expect(find.text('Lokasi disimpan.'), findsOneWidget);
    expect(api.panggilan.where((e) => e == 'GET /relawan/ketersediaan').length, 2);
  });

  testWidgets('lokasi di luar kota ditolak validasi tanpa request PUT', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tidak Tersedia'), d: () => daftar([]));
    await tampil(t, TugasRelawanPage(api: api));
    await t.enterText(find.byKey(const Key('lat')), '-5.0');
    await t.tap(find.text('Simpan lokasi'));
    await t.pump();
    expect(find.text('Lokasi di luar Kota Bandung.'), findsOneWidget);
    expect(api.panggilan.where((e) => e.startsWith('PUT')), isEmpty);
  });

  testWidgets('status Bertugas: lokasi terkunci dengan penjelasan', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Bertugas'), d: () => daftar([]));
    await tampil(t, TugasRelawanPage(api: api));
    expect(find.textContaining('sedang bertugas'), findsOneWidget);
    expect(find.text('Simpan lokasi'), findsNothing);
    expect(find.text('Gunakan lokasi saya'), findsNothing);
    expect(find.byKey(const Key('lat')), findsNothing);
    expect(find.byKey(const Key('lng')), findsNothing);
  });

  testWidgets('409 saat menyimpan lokasi: pesan jelas, dimuat ulang, terkunci', (t) async {
    var status = 'Tersedia';
    final api = FakeApi()..handler = dasar(k: () => ket(status), d: () => daftar([]), aksi: (m, p) { status = 'Bertugas'; return const ApiException('Relawan sedang bertugas.', 409); });
    await tampil(t, TugasRelawanPage(api: api));
    await t.tap(find.text('Simpan lokasi'));
    await t.pumpAndSettle();
    expect(find.textContaining('Relawan sedang bertugas.'), findsOneWidget);
    expect(find.text('Simpan lokasi'), findsNothing);
    expect(find.textContaining('sedang bertugas, jadi'), findsOneWidget);
  });

  testWidgets('422 saat menyimpan lokasi menampilkan pesan API, tombol aktif lagi', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tidak Tersedia'), d: () => daftar([]), aksi: (m, p) => const ApiException('Lokasi di luar Kota Bandung.', 422));
    await tampil(t, TugasRelawanPage(api: api));
    await t.tap(find.text('Simpan lokasi'));
    await t.pumpAndSettle();
    expect(find.text('Lokasi di luar Kota Bandung.'), findsOneWidget);
    expect(find.text('Lokasi disimpan.'), findsNothing);
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Simpan lokasi')).onPressed, isNotNull);
  });

  testWidgets('daftar penugasan tampil dengan aksi sesuai status', (t) async {
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => daftar([
      tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima'),
      tugas(2, 'FS-2612-0002', 'Diterima', 'Relawan Ditemukan'),
      tugas(3, 'FS-2612-0003', 'Diterima', 'Dalam Perjalanan'),
    ]));
    await tampil(t, TugasRelawanPage(api: api));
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
    await tampil(t, TugasRelawanPage(api: api));
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });

  testWidgets('error daftar lalu coba lagi', (t) async {
    var gagal = true;
    final api = FakeApi()..handler = dasar(k: () => ket('Tersedia'), d: () => gagal ? const ApiException('Tidak dapat terhubung ke server.') : daftar([tugas(1, 'FS-2612-0001', 'Menunggu Respons', 'Permintaan Diterima')]));
    await tampil(t, TugasRelawanPage(api: api));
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
    await tampil(t, TugasRelawanPage(api: api));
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
    await tampil(t, TugasRelawanPage(api: api));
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
    await tampil(t, TugasRelawanPage(api: api));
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
    await tampil(t, TugasRelawanPage(api: api));
    await t.tap(dalam(1, 'Terima'));
    await t.pumpAndSettle();
    expect(find.textContaining('Penugasan tidak dapat diterima.'), findsOneWidget);
    expect(find.text('Belum ada penugasan'), findsOneWidget);
  });
}
