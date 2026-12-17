import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/modules/assistance/ajukan_permintaan_page.dart';
import 'package:floodsense_app/modules/assistance/lokasi_service.dart';
import 'package:floodsense_app/modules/assistance/tugas_relawan_page.dart';

class FakeApi extends Api {
  @override
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async =>
      path == '/relawan/ketersediaan' ? {'success': true, 'data': {'status_ketersediaan': 'Tersedia', 'latitude_terkini': null, 'longitude_terkini': null}} : {'success': true, 'data': []};
}

class LokasiTiruan extends LokasiService {
  final Future<LokasiHasil> Function() hasil;
  int dipanggil = 0;
  LokasiTiruan(this.hasil);
  @override Future<LokasiHasil> ambilLokasi() { dipanggil++; return hasil(); }
}

Future<void> tampil(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: floodTheme(), home: w));
  await t.pumpAndSettle();
}

String nilai(WidgetTester t, String k) => t.widget<TextFormField>(find.descendant(of: find.byKey(Key(k)), matching: find.byType(TextFormField))).controller!.text;

final layar = <String, Widget Function(LokasiService)>{
  'Ajukan Permintaan': (l) => AjukanPermintaanPage(api: FakeApi(), lokasi: l),
  'Tugas Relawan': (l) => TugasRelawanPage(api: FakeApi(), lokasi: l),
};

void main() {
  for (final e in layar.entries) {
    group(e.key, () {
      testWidgets('lokasi berhasil mengisi kolom dan kolom tetap bisa diedit', (t) async {
        await tampil(t, e.value(LokasiTiruan(() async => const LokasiHasil.sukses(-6.95, 107.65))));
        await t.tap(find.text('Gunakan lokasi saya'));
        await t.pumpAndSettle();
        expect(nilai(t, 'lat'), '-6.950000');
        expect(nilai(t, 'lng'), '107.650000');
        expect(find.text('Lokasi Anda sudah diisikan.'), findsOneWidget);
        await t.enterText(find.byKey(const Key('lat')), '-6.9');
        expect(nilai(t, 'lat'), '-6.9');
      });

      testWidgets('izin ditolak menampilkan pesan dan kolom tidak berubah', (t) async {
        await tampil(t, e.value(LokasiTiruan(() async => const LokasiHasil.gagal(LokasiGalat.izinDitolak))));
        await t.tap(find.text('Gunakan lokasi saya'));
        await t.pumpAndSettle();
        expect(find.textContaining('Izin lokasi ditolak.'), findsOneWidget);
        expect(nilai(t, 'lat'), '-6.9175');
        expect(nilai(t, 'lng'), '107.6191');
      });

      testWidgets('di luar batas Kota Bandung: pesan tampil, kolom tidak berubah', (t) async {
        await tampil(t, e.value(LokasiTiruan(() async => const LokasiHasil.sukses(-6.2, 106.8))));
        await t.tap(find.text('Gunakan lokasi saya'));
        await t.pumpAndSettle();
        expect(find.textContaining('di luar Kota Bandung'), findsOneWidget);
        expect(nilai(t, 'lat'), '-6.9175');
        expect(nilai(t, 'lng'), '107.6191');
      });

      testWidgets('tombol nonaktif dengan indikator selama mengambil lokasi', (t) async {
        final c = Completer<LokasiHasil>();
        final l = LokasiTiruan(() => c.future);
        await tampil(t, e.value(l));
        await t.tap(find.text('Gunakan lokasi saya'));
        await t.pump();
        expect(find.text('Mengambil lokasi...'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await t.tap(find.text('Mengambil lokasi...'), warnIfMissed: false);
        await t.pump();
        expect(l.dipanggil, 1);
        c.complete(const LokasiHasil.sukses(-6.95, 107.65));
        await t.pumpAndSettle();
        expect(find.text('Gunakan lokasi saya'), findsOneWidget);
      });
    });
  }

  test('pesan untuk setiap kegagalan berbahasa Indonesia dan berbeda', () {
    final pesan = [for (final g in LokasiGalat.values) LokasiHasil.gagal(g).pesan];
    expect(pesan.toSet().length, LokasiGalat.values.length);
    expect(LokasiHasil.gagal(LokasiGalat.izinDitolakPermanen).pesan, contains('permanen'));
    expect(LokasiHasil.gagal(LokasiGalat.layananMati).pesan, contains('GPS'));
    expect(LokasiHasil.gagal(LokasiGalat.waktuHabis).pesan, contains('tepat waktu'));
  });

  test('dalamKotaBandung', () {
    expect(dalamKotaBandung(-6.9175, 107.6191), isTrue);
    expect(dalamKotaBandung(-6.2, 106.8), isFalse);
  });
}
