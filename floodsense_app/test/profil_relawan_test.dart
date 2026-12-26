import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/modules/assistance/lengkapi_profil_page.dart';
import 'package:floodsense_app/modules/assistance/tugas_relawan_page.dart';
import 'lokasi_tiruan.dart';
import 'peta_test.dart' show TileTiruan;
import 'tugas_relawan_test.dart' show FakeApi, tampil;

Widget halamanTugas(FakeApi api) => TugasRelawanPage(api: api, lokasi: LokasiTiruan.gagal(), tileProvider: TileTiruan());

const peringatan = 'Lengkapi keahlian agar Anda diprioritaskan untuk permintaan yang sesuai.';

Map<String, dynamic> profil({List<String> keahlian = const [], String? kecamatan}) => {
      'success': true,
      'data': {'keahlian': keahlian, 'kecamatan': kecamatan, 'status_ketersediaan': 'Tidak Tersedia', 'latitude': null, 'longitude': null, 'profil_lengkap': keahlian.isNotEmpty && kecamatan != null},
    };

/// Server tiruan: profil berubah setelah PUT.
FakeApi server({Map<String, dynamic>? awal, ApiException? gagalSimpan}) {
  var isi = awal ?? profil();
  return FakeApi()
    ..handler = (m, p, b) {
      if (p == '/penugasan') return {'success': true, 'data': []};
      if (p == '/relawan/ketersediaan') return {'success': true, 'data': {'status_ketersediaan': 'Tidak Tersedia'}};
      if (m == 'PUT') {
        if (gagalSimpan != null) return gagalSimpan;
        isi = profil(keahlian: List<String>.from(b!['keahlian'] as List), kecamatan: b['kecamatan'] as String);
      }
      return isi;
    };
}

Future<void> isiDanSimpan(WidgetTester t) async {
  await t.tap(find.widgetWithText(FilterChip, 'Makanan'));
  await t.tap(find.widgetWithText(FilterChip, 'Air bersih'));
  await t.enterText(find.byKey(const Key('kecamatan')), ' Sumur Bandung ');
  await t.tap(find.widgetWithText(FilledButton, 'Simpan'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('profil kosong tidak bisa disimpan tanpa keahlian dan kecamatan', (t) async {
    final api = server();
    await tampil(t, LengkapiProfilPage(api: api));
    await t.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await t.pump();
    expect(find.text('Pilih minimal satu keahlian.'), findsOneWidget);
    expect(find.text('Kecamatan wajib diisi.'), findsOneWidget);
    expect(api.panggilan.where((e) => e.startsWith('PUT')), isEmpty);
  });

  testWidgets('isian lama tampil terpilih', (t) async {
    await tampil(t, LengkapiProfilPage(api: server(awal: profil(keahlian: ['obat'], kecamatan: 'Coblong'))));
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Obat-obatan')).selected, isTrue);
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Makanan')).selected, isFalse);
    expect(find.text('Coblong'), findsOneWidget);
  });

  testWidgets('simpan mengirim keahlian dan kecamatan', (t) async {
    final api = server();
    await tampil(t, LengkapiProfilPage(api: api));
    await isiDanSimpan(t);
    final i = api.panggilan.indexOf('PUT /relawan/profil');
    expect(api.bodies[i], {'keahlian': ['makanan', 'air_bersih'], 'kecamatan': 'Sumur Bandung'});
  });

  testWidgets('error dari server tampil dan isian tetap ada', (t) async {
    await tampil(t, LengkapiProfilPage(api: server(gagalSimpan: const ApiException('Keahlian tidak dikenal.', 422))));
    await isiDanSimpan(t);
    expect(find.text('Keahlian tidak dikenal.'), findsOneWidget);
    expect(find.text(' Sumur Bandung '), findsOneWidget);
  });

  testWidgets('gagal memuat: form tidak tampil, bisa coba lagi', (t) async {
    var gagal = true;
    final api = FakeApi()..handler = (m, p, b) => gagal ? const ApiException('Tidak dapat terhubung ke server.') : profil();
    await tampil(t, LengkapiProfilPage(api: api));
    expect(find.text('Simpan'), findsNothing);
    gagal = false;
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('kartu peringatan tampil, membuka profil, lalu hilang setelah disimpan', (t) async {
    await tampil(t, halamanTugas(server()));
    expect(find.text(peringatan), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Lengkapi Profil'));
    await t.pumpAndSettle();
    await isiDanSimpan(t);
    expect(find.text('Tugas Relawan'), findsOneWidget);
    expect(find.text(peringatan), findsNothing);
  });

  testWidgets('profil lengkap: tanpa peringatan, tombol profil tetap ada', (t) async {
    await tampil(t, halamanTugas(server(awal: profil(keahlian: ['obat'], kecamatan: 'Coblong'))));
    expect(find.text(peringatan), findsNothing);
    await t.tap(find.byTooltip('Profil relawan'));
    await t.pumpAndSettle();
    expect(find.text('Simpan'), findsOneWidget);
  });
}
