import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/antrean_verifikasi_page.dart';
import 'package:floodsense_app/modules/command_center/admin_home.dart';

class FakeApi extends Api {
  final List<String> panggilan = [];
  final List<Map<String, dynamic>?> bodies = [];
  Object Function(String path, Map<String, dynamic>? body)? handler;
  @override
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async {
    panggilan.add('${body == null ? 'GET' : 'POST'} $path');
    bodies.add(body);
    final r = handler!(path, body);
    if (r is ApiException) throw r;
    return r as Map<String, dynamic>;
  }
}

Map<String, dynamic> item(int id, String kode, String tingkat, int skor) => {
      'id_bantuan': id, 'kode_permintaan': kode, 'status_bantuan': 'Menunggu Verifikasi', 'skor_prioritas': skor, 'tingkat_prioritas': tingkat,
      'jumlah_orang': 4, 'kategori_bantuan': ['evakuasi', 'obat'], 'kondisi_rentan': ['lansia'], 'kecamatan': 'Bandung Kulon', 'kelurahan': 'Caringin',
      'dibuat_pada': '2026-12-15T10:00:00+07:00', 'warga': {'name': 'Siti', 'phone': '0812'},
    };

Map<String, dynamic> antrean(List<Map<String, dynamic>> d) => {'success': true, 'data': d, 'meta': {'page': 1, 'last_page': 1, 'total': d.length}};
final dua = antrean([item(1, 'FS-2612-0001', 'Darurat', 77), item(2, 'FS-2612-0002', 'Sedang', 29)]);

Future<void> tampil(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  await t.pumpAndSettle();
}

// Beranda memiliki proses pemuatan berkala dan peta, jadi gunakan langkah
// waktu terbatas, lalu verifikasi hasil yang benar-benar tampil.
Future<void> tampilBeranda(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('beranda admin: tombol Antrean Verifikasi membuka layar', (t) async {
    final api = FakeApi()..handler = (path, _) =>
        path.startsWith('/early-warning/') || path == '/regions'
            ? const ApiException('Data pemantauan tidak tersedia', 403)
            : antrean([]);
    await tampilBeranda(t, AdminHome(user: const {'name': 'Admin', 'role': 'admin'}, onLogout: () async {}, api: api));
    expect(find.text('Antrean bantuan'), findsOneWidget);
    await t.tap(find.text('Antrean bantuan'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Belum ada permintaan menunggu'), findsOneWidget);
  });

  testWidgets('daftar tampil dengan kode, badge, detail', (t) async {
    final api = FakeApi()..handler = (_, __) => dua;
    await tampil(t, AntreanVerifikasiPage(api: api));
    expect(api.panggilan, ['GET /permintaan/antrean']);
    expect(find.text('FS-2612-0001'), findsOneWidget);
    expect(find.text('Darurat · skor 77'), findsOneWidget);
    expect(find.text('Sedang · skor 29'), findsOneWidget);
    expect(find.text('4 orang · Siti'), findsNWidgets(2));
    expect(find.text('Evakuasi, Obat-obatan'), findsNWidgets(2));
    expect(find.text('Rentan: Lansia'), findsNWidgets(2));
    expect(find.text('Caringin, Bandung Kulon'), findsNWidgets(2));
    expect(find.text('15/12/2026 10:00 WIB'), findsNWidgets(2));
  });

  testWidgets('keadaan kosong', (t) async {
    final api = FakeApi()..handler = (_, __) => antrean([]);
    await tampil(t, AntreanVerifikasiPage(api: api));
    expect(find.text('Belum ada permintaan menunggu'), findsOneWidget);
  });

  testWidgets('error lalu coba lagi', (t) async {
    var gagal = true;
    final api = FakeApi()..handler = (_, __) => gagal ? const ApiException('Tidak dapat terhubung ke server.') : dua;
    await tampil(t, AntreanVerifikasiPage(api: api));
    expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
    gagal = false;
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();
    expect(find.text('FS-2612-0001'), findsOneWidget);
  });

  testWidgets('403 menampilkan pesan akses admin', (t) async {
    final api = FakeApi()..handler = (_, __) => const ApiException('Forbidden', 403);
    await tampil(t, AntreanVerifikasiPage(api: api));
    expect(find.text('Akun ini tidak memiliki akses admin.'), findsOneWidget);
  });

  testWidgets('verifikasi sukses: snackbar dan kartu hilang', (t) async {
    final api = FakeApi()..handler = (p, b) => b != null ? {'success': true, 'data': {'kode_permintaan': 'FS-2612-0001', 'status_bantuan': 'Permintaan Diterima'}} : dua;
    await tampil(t, AntreanVerifikasiPage(api: api));
    await t.tap(find.descendant(of: find.byKey(const Key('kartu-1')), matching: find.text('Verifikasi')));
    await t.pumpAndSettle();
    expect(api.panggilan, contains('POST /permintaan/1/verifikasi'));
    expect(find.byKey(const Key('kartu-1')), findsNothing);
    expect(find.byKey(const Key('kartu-2')), findsOneWidget);
    expect(find.textContaining('Permintaan diverifikasi: FS-2612-0001'), findsOneWidget);
  });

  testWidgets('tolak dengan alasan terlalu pendek ditolak validasi', (t) async {
    final api = FakeApi()..handler = (_, __) => dua;
    await tampil(t, AntreanVerifikasiPage(api: api));
    await t.tap(find.descendant(of: find.byKey(const Key('kartu-1')), matching: find.text('Tolak')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('alasan')), 'abc');
    await t.tap(find.text('Tolak permintaan'));
    await t.pumpAndSettle();
    expect(find.text('Alasan minimal 5 karakter.'), findsOneWidget);
    expect(api.panggilan, ['GET /permintaan/antrean']);
  });

  testWidgets('tolak sukses mengirim alasan dan menghapus kartu', (t) async {
    final api = FakeApi()..handler = (p, b) => b != null ? {'success': true, 'data': {'kode_permintaan': 'FS-2612-0002', 'status_bantuan': 'Ditolak'}} : dua;
    await tampil(t, AntreanVerifikasiPage(api: api));
    await t.tap(find.descendant(of: find.byKey(const Key('kartu-2')), matching: find.text('Tolak')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('alasan')), 'Data tidak lengkap');
    await t.tap(find.text('Tolak permintaan'));
    await t.pumpAndSettle();
    expect(api.panggilan.last, 'POST /permintaan/2/tolak');
    expect(api.bodies.last, {'alasan': 'Data tidak lengkap'});
    expect(find.byKey(const Key('kartu-2')), findsNothing);
  });

  testWidgets('409: pesan jelas dan daftar dimuat ulang', (t) async {
    var sudah = false;
    final api = FakeApi()..handler = (p, b) {
      if (b != null) { sudah = true; return const ApiException('Status bukan Menunggu Verifikasi.', 409); }
      return sudah ? antrean([item(2, 'FS-2612-0002', 'Sedang', 29)]) : dua;
    };
    await tampil(t, AntreanVerifikasiPage(api: api));
    await t.tap(find.descendant(of: find.byKey(const Key('kartu-1')), matching: find.text('Verifikasi')));
    await t.pumpAndSettle();
    expect(find.textContaining('sudah diproses admin lain'), findsOneWidget);
    expect(api.panggilan.where((e) => e == 'GET /permintaan/antrean').length, 2);
    expect(find.byKey(const Key('kartu-1')), findsNothing);
  });
}
