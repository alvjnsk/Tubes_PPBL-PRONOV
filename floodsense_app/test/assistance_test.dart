import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/ajukan_permintaan_page.dart';
import 'package:floodsense_app/modules/assistance/lacak_status_page.dart';
import 'package:floodsense_app/modules/early_warning/citizen_home.dart';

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

Map<String, dynamic> permintaan({String status = 'Relawan Ditemukan', Map<String, dynamic>? relawan}) => {
      'success': true,
      'data': {
        'kode_permintaan': 'FS-2612-0001', 'status_bantuan': status, 'tingkat_prioritas': 'Darurat', 'skor_prioritas': 77,
        'jumlah_orang': 4, 'kategori_bantuan': ['evakuasi', 'obat'], 'kondisi_rentan': ['lansia'], 'kecamatan': 'Bandung Kulon', 'kelurahan': 'Caringin',
        'ketinggian_air': 85, 'dibuat_pada': '2026-12-15T10:00:00+07:00',
        'riwayat': [
          {'status': 'Menunggu Verifikasi', 'catatan': 'Permintaan dikirim warga.', 'waktu': '2026-12-15T10:00:00+07:00'},
          {'status': 'Permintaan Diterima', 'catatan': null, 'waktu': '2026-12-15T10:05:00+07:00'},
        ],
        'relawan': relawan,
      },
    };

Future<void> tampil(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  await t.pumpAndSettle();
}

Future<void> isiFormValid(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('kecamatan')), 'Bandung Kulon');
  await t.tap(find.text('Evakuasi'));
  await t.pump();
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
  testWidgets('beranda warga: tombol Minta Bantuan membuka Lacak Status', (t) async {
    final api = FakeApi()..handler = (path, _) =>
        path.startsWith('/early-warning/') || path == '/regions'
            ? const ApiException('Data pemantauan tidak tersedia', 403)
            : {'success': true, 'data': null};
    await tampilBeranda(t, CitizenHome(user: const {'name': 'Warga', 'role': 'warga'}, onLogout: () async {}, api: api));
    expect(find.text('Minta bantuan'), findsOneWidget);
    await t.tap(find.text('Minta bantuan'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Status Bantuan'), findsOneWidget);
    expect(find.text('Ajukan Permintaan'), findsOneWidget);
  });

  group('Lacak status', () {
    testWidgets('data kosong menampilkan tombol Ajukan Permintaan', (t) async {
      final api = FakeApi()..handler = (_, __) => {'success': true, 'data': null};
      await tampil(t, LacakStatusPage(api: api));
      expect(find.text('Belum ada permintaan'), findsOneWidget);
      await t.tap(find.text('Ajukan Permintaan'));
      await t.pumpAndSettle();
      expect(find.text('Kirim Permintaan'), findsOneWidget);
    });

    testWidgets('menampilkan kode, status, skor, relawan, dan timeline', (t) async {
      final api = FakeApi()..handler = (_, __) => permintaan(relawan: {'nama': 'Budi Relawan', 'jarak_km': 1.5});
      await tampil(t, LacakStatusPage(api: api));
      expect(find.text('FS-2612-0001'), findsOneWidget);
      expect(find.text('Relawan Ditemukan'), findsOneWidget);
      expect(find.text('Darurat · skor 77'), findsOneWidget);
      expect(find.text('Budi Relawan'), findsOneWidget);
      expect(find.text('1,5 km'), findsOneWidget);
      expect(find.text('Menunggu Verifikasi'), findsOneWidget);
      expect(find.text('Permintaan dikirim warga.'), findsOneWidget);
      expect(find.text('15/12/2026 10:00 WIB'), findsWidgets);
      expect(find.text('Ajukan Permintaan Baru'), findsNothing);
    });

    testWidgets('pull-to-refresh memanggil API lagi', (t) async {
      final api = FakeApi()..handler = (_, __) => permintaan();
      await tampil(t, LacakStatusPage(api: api));
      expect(api.panggilan.length, 1);
      await t.drag(find.byType(ListView), const Offset(0, 1500));
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(api.panggilan.length, 2);
    });

    testWidgets('error ditampilkan dan bisa dicoba lagi', (t) async {
      var gagal = true;
      final api = FakeApi()..handler = (_, __) => gagal ? const ApiException('Tidak dapat terhubung ke server.') : permintaan();
      await tampil(t, LacakStatusPage(api: api));
      expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
      gagal = false;
      await t.tap(find.text('Coba lagi'));
      await t.pumpAndSettle();
      expect(find.text('FS-2612-0001'), findsOneWidget);
    });

    testWidgets('status Selesai menawarkan permintaan baru; banner setelah kirim', (t) async {
      final api = FakeApi()..handler = (_, __) => permintaan(status: 'Selesai');
      await tampil(t, LacakStatusPage(api: api, baruTerkirim: true));
      expect(find.text('Ajukan Permintaan Baru'), findsOneWidget);
      expect(find.text('Permintaan terkirim. Simpan kodenya untuk melacak.'), findsOneWidget);
    });
  });

  group('Form ajukan permintaan', () {
    testWidgets('validasi klien: jumlah < 1 dan kategori kosong tidak mengirim', (t) async {
      final api = FakeApi()..handler = (_, __) => permintaan();
      await tampil(t, AjukanPermintaanPage(api: api));
      await t.enterText(find.byKey(const Key('jumlah')), '0');
      await t.tap(find.text('Kirim Permintaan'));
      await t.pump();
      expect(find.text('Jumlah orang minimal 1'), findsOneWidget);
      expect(find.text('Pilih minimal satu kategori bantuan.'), findsOneWidget);
      expect(find.text('Wajib diisi'), findsOneWidget);
      expect(api.panggilan, isEmpty);
    });

    testWidgets('sukses mengirim body benar lalu membuka Lacak Status', (t) async {
      final api = FakeApi()..handler = (p, b) => b != null ? {'success': true, 'data': {'kode_permintaan': 'FS-2612-0001'}} : permintaan();
      await tampil(t, AjukanPermintaanPage(api: api));
      await isiFormValid(t);
      await t.tap(find.text('Lansia'));
      await t.tap(find.text('Kirim Permintaan'));
      await t.pumpAndSettle();
      final body = api.bodies.first!;
      expect(api.panggilan.first, 'POST /permintaan');
      expect(body['jumlah_orang'], 1);
      expect(body['kategori_bantuan'], ['evakuasi']);
      expect(body['kondisi_rentan'], ['lansia']);
      expect(body['latitude'], -6.9175);
      expect(body['longitude'], 107.6191);
      expect(body.containsKey('deskripsi'), isFalse);
      expect(find.text('Status Bantuan'), findsOneWidget);
      expect(find.text('Permintaan terkirim. Simpan kodenya untuk melacak.'), findsOneWidget);
    });

    testWidgets('409 menampilkan dialog berisi kode permintaan aktif', (t) async {
      final api = FakeApi()..handler = (p, b) => b != null ? const ApiException('Anda masih memiliki permintaan aktif.', 409) : permintaan();
      await tampil(t, AjukanPermintaanPage(api: api));
      await isiFormValid(t);
      await t.tap(find.text('Kirim Permintaan'));
      await t.pumpAndSettle();
      expect(find.text('Permintaan masih aktif'), findsOneWidget);
      expect(find.textContaining('FS-2612-0001'), findsOneWidget);
      await t.tap(find.text('Lihat status'));
      await t.pumpAndSettle();
      expect(find.text('Status Bantuan'), findsOneWidget);
    });

    testWidgets('422 menampilkan pesan server dan form tetap terbuka', (t) async {
      final api = FakeApi()..handler = (_, __) => const ApiException('Lokasi di luar Kota Bandung.', 422);
      await tampil(t, AjukanPermintaanPage(api: api));
      await isiFormValid(t);
      await t.tap(find.text('Kirim Permintaan'));
      await t.pumpAndSettle();
      expect(find.text('Lokasi di luar Kota Bandung.'), findsOneWidget);
      expect(find.text('Kirim Permintaan'), findsOneWidget);
    });
  });
}
