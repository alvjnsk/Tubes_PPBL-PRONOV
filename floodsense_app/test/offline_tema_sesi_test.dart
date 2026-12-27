import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/core/sesi_cubit.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/core/theme_cubit.dart';
import 'package:floodsense_app/main.dart';
import 'package:floodsense_app/modules/early_warning/citizen_home.dart';
import 'package:floodsense_app/modules/assistance/antrean_verifikasi_page.dart';
import 'package:floodsense_app/modules/assistance/cubits/ajukan_permintaan_cubit.dart';
import 'package:floodsense_app/modules/assistance/cubits/antrean_cubit.dart';
import 'package:floodsense_app/modules/assistance/cubits/profil_relawan_cubit.dart';
import 'package:floodsense_app/modules/assistance/cubits/status_bantuan_cubit.dart';
import 'package:floodsense_app/modules/assistance/cubits/tugas_relawan_cubit.dart';
import 'package:floodsense_app/modules/assistance/lacak_status_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'admin_antrean_test.dart' show dua;
import 'assistance_test.dart' show permintaan;
import 'bungkus.dart';
import 'lokasi_tiruan.dart';
import 'tugas_relawan_test.dart' show daftar, ket, tugas;

const putus = ApiException('Tidak dapat terhubung ke server.');
const warga = {'name': 'Siti', 'email': 'siti@contoh.test', 'role': 'warga', 'region': 'Regol'};

class ApiTiruan extends Api {
  Object Function(String metode, String path) jawab;
  final List<String> panggilan = [];
  ApiTiruan(this.jawab, {super.db});
  Future<Map<String, dynamic>> _jalan(String metode, String path) async {
    panggilan.add('$metode $path');
    final r = jawab(metode, path);
    if (r is ApiException) throw r;
    return r as Map<String, dynamic>;
  }
  @override Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) => _jalan(body == null ? 'GET' : 'POST', path);
  @override Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) => _jalan('PUT', path);
}

void ukuran(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 4000);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 0.8;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Beranda memuat data berkala, jadi pumpAndSettle tidak dipakai di sana.
Future<void> tunggu(WidgetTester t) async { for (var i = 0; i < 10; i++) { await t.pump(const Duration(milliseconds: 100)); } }

void main() {
  group('Sesi', () {
    final tersimpan = {'user': jsonEncode(warga), 'remembered_identifier': 'siti@contoh.test', 'theme_mode': 'dark'};

    testWidgets('dibuka ulang tanpa jaringan: tetap masuk dengan data tersimpan', (t) async {
      ukuran(t);
      final prefs = await prefTiruan(prefs: tersimpan, token: 'tok');
      final api = ApiTiruan((_, _) => putus);
      await t.pumpWidget(FloodSenseApp(api: api, prefs: prefs));
      await tunggu(t);
      expect(find.byType(CitizenHome), findsOneWidget);
      expect(find.text('Masuk ke Akun Anda'), findsNothing);
      expect(api.token, 'tok');
    });

    testWidgets('sesi habis di halaman modul: halaman tertutup, kembali ke login, data terhapus', (t) async {
      ukuran(t);
      final db = DbTiruan();
      final prefs = await prefTiruan(prefs: tersimpan, token: 'tok');
      final api = Api(db: db, client: MockClient((r) async => switch (r.url.path) {
        '/api/auth/me' => http.Response(jsonEncode({'user': warga}), 200),
        '/api/permintaan/saya' => http.Response('{"message":"Unauthenticated."}', 401),
        _ => http.Response('{"message":"Tidak tersedia."}', 403),
      }));
      await t.pumpWidget(FloodSenseApp(api: api, prefs: prefs));
      await tunggu(t);
      await db.save('permintaan_saya', '{"kode_permintaan":"FS-LAMA"}');
      await t.tap(find.text('Minta bantuan'));
      await tunggu(t);
      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
      expect(find.text('Status Bantuan'), findsNothing);
      expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
      expect([api.token, prefs.token, prefs.user], [null, null, null]);
      expect(db.isi, isEmpty);
    });

    test('keluar tanpa jaringan tetap menghapus sesi; tema dan email yang diingat bertahan', () async {
      final db = DbTiruan();
      final prefs = await prefTiruan(prefs: tersimpan, token: 'tok');
      final cubit = SesiCubit(ApiTiruan((_, _) => putus, db: db), prefs);
      await db.save('antrean', '[]');
      await cubit.keluar();
      expect(cubit.state.user, isNull);
      expect([prefs.token, prefs.user], [null, null]);
      expect(db.isi, isEmpty);
      expect(prefs.themeMode, 'dark');
      expect((await SharedPreferences.getInstance()).getString('remembered_identifier'), 'siti@contoh.test');
    });

    test('masuk menyimpan sesi: token tidak ada di SharedPreferences', () async {
      final prefs = await prefTiruan();
      final api = ApiTiruan((_, _) => putus);
      final cubit = SesiCubit(api, prefs);
      api.token = 'rahasia-uji';
      await cubit.masuk(warga);
      expect([prefs.token, prefs.user], ['rahasia-uji', warga]);
      final sp = await SharedPreferences.getInstance();
      expect(sp.getKeys().map((k) => '${sp.get(k)}').join(), isNot(contains('rahasia-uji')));
    });

    test('login salah (401 tanpa token) bukan sesi habis', () async {
      var dipanggil = 0;
      final api = Api(client: MockClient((_) async => http.Response('{"message":"Salah."}', 401)))..onUnauthorized = () => dipanggil++;
      await expectLater(api.request('/auth/login', body: {}), throwsA(isA<ApiException>()));
      expect(dipanggil, 0);
      api.token = 'tok';
      await expectLater(api.request('/penugasan'), throwsA(isA<ApiException>()));
      expect(dipanggil, 1);
    });
  });

  group('Tema', () {
    testWidgets('tombol di login mengubah tema dan pilihannya tersimpan', (t) async {
      ukuran(t);
      final prefs = await prefTiruan();
      await t.pumpWidget(FloodSenseApp(api: ApiTiruan((_, _) => putus), prefs: prefs));
      await t.pumpAndSettle();
      Color latar() => Theme.of(t.element(find.text('Masuk ke Akun Anda'))).scaffoldBackgroundColor;
      expect(latar(), Palet.terang.latar);
      await t.tap(find.byTooltip('Pakai mode gelap'));
      await t.pumpAndSettle();
      expect(latar(), Palet.gelap.latar);
      expect(prefs.themeMode, 'dark');
      expect(ThemeCubit(prefs).state, ThemeMode.dark);
    });

    test('teks di tiap latar memenuhi kontras 4,5:1 di kedua mode', () {
      double kontras(Color a, Color b) {
        final x = a.computeLuminance(), y = b.computeLuminance();
        return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
      }
      for (final p in [Palet.terang, Palet.gelap]) {
        for (final (teks, latar) in [
          (p.tinta, p.latar), (p.tinta, p.kartu), (p.tinta, p.lembut), (p.tinta, p.isian), (p.tinta, p.peringatanLatar), (p.redup, p.latar), (p.redup, p.kartu),
          (p.redup, p.lembut), (p.biru, p.kartu), (p.biru, p.lembut), (p.galat, p.kartu), (p.galat, p.latar), (p.galat, p.galatLatar), (p.sukses, p.suksesLatar), (Colors.white, p.tombol),
        ]) {
          expect(kontras(teks, latar), greaterThanOrEqualTo(4.5), reason: '$teks di atas $latar');
        }
      }
    });
  });

  group('Offline', () {
    testWidgets('status bantuan: data tersimpan tampil dengan penanda, lalu sinkron saat jaringan kembali', (t) async {
      ukuran(t);
      final db = DbTiruan(), koneksi = KoneksiTiruan();
      await db.save('permintaan_saya', jsonEncode(permintaan(status: 'Permintaan Diterima')['data']));
      Object jawaban = putus;
      final api = ApiTiruan((_, _) => jawaban, db: db);
      await pasang(t, LacakStatusPage(api: api), koneksi: koneksi);
      await t.pumpAndSettle();
      expect(find.text('FS-2612-0001'), findsOneWidget);
      expect(find.text('Offline. Data tersimpan per 24/12 08.30'), findsOneWidget);

      koneksi.ubah(false);
      await t.pumpAndSettle();
      jawaban = permintaan(status: 'Dalam Perjalanan');
      koneksi.ubah(true);
      await t.pumpAndSettle();
      expect(find.text('Dalam Perjalanan'), findsOneWidget);
      expect(find.textContaining('Offline'), findsNothing);
      expect(jsonDecode(db.isi['permintaan_saya']!.json)['status_bantuan'], 'Dalam Perjalanan');
    });

    test('tanpa data tersimpan, kegagalan jaringan tampil sebagai error', () async {
      final cubit = StatusBantuanCubit(ApiTiruan((_, _) => putus, db: DbTiruan()));
      await cubit.buka();
      expect([cubit.state.error, cubit.state.offline], [putus.message, false]);
    });

    test('permintaan terkirim menghapus salinan permintaan lama', () async {
      final db = DbTiruan();
      await db.save('permintaan_saya', '{}');
      final cubit = AjukanPermintaanCubit(ApiTiruan((_, _) => {'success': true}, db: db));
      await cubit.kirim({});
      expect(cubit.state.hasil, HasilAjukan.terkirim);
      expect(db.isi, isEmpty);
    });

    testWidgets('antrean: aksi offline ditolak dengan pesan dan kartu tetap ada', (t) async {
      ukuran(t);
      final db = DbTiruan();
      await db.save('antrean', jsonEncode(dua['data']));
      final api = ApiTiruan((_, _) => putus, db: db);
      await pasang(t, AntreanVerifikasiPage(api: api));
      await t.pumpAndSettle();
      expect(find.textContaining('Offline.'), findsOneWidget);
      await t.tap(find.text('Verifikasi').first);
      await t.pumpAndSettle();
      expect(find.text(putus.message), findsOneWidget);
      expect(find.byKey(const Key('kartu-1')), findsOneWidget);
    });

    test('antrean: permintaan yang sudah diverifikasi hilang dari salinan', () async {
      final db = DbTiruan();
      final cubit = AntreanCubit(ApiTiruan((_, _) => dua, db: db));
      await cubit.buka();
      await cubit.verifikasi(cubit.state.items.first);
      expect([for (final e in jsonDecode(db.isi['antrean']!.json) as List) e['id_bantuan']], [2]);
    });

    test('tugas relawan: data tersimpan terbaca dan GPS tidak dikirim saat offline', () async {
      final db = DbTiruan(), lokasi = LokasiTiruan.sukses();
      await db.save('relawan_ketersediaan', jsonEncode(ket('Tersedia', lat: -6.9, lng: 107.6)['data']));
      await db.save('penugasan', jsonEncode(daftar([tugas(1, 'FS-2612-0001', 'Diterima', 'Relawan Ditemukan')])['data']));
      final api = ApiTiruan((_, _) => putus, db: db);
      final cubit = TugasRelawanCubit(api, lokasi: lokasi);
      await cubit.buka();
      expect(cubit.state.tugas, hasLength(1));
      expect([cubit.state.offline, cubit.state.errorKet, cubit.state.errorDaftar], [true, null, null]);
      expect(lokasi.dipanggil, 0);
      expect(api.panggilan.where((p) => p.startsWith('PUT')), isEmpty);
    });

    test('profil relawan: salinan dipakai saat offline', () async {
      final db = DbTiruan();
      await db.save(kunciProfilRelawan, '{"keahlian":["obat"],"kecamatan":"Coblong"}');
      final cubit = ProfilRelawanCubit(ApiTiruan((_, _) => putus, db: db));
      await cubit.muat();
      expect([cubit.state.profil!['kecamatan'], cubit.state.offline, cubit.state.errorMuat], ['Coblong', true, null]);
    });

    test('halaman ditutup sebelum respons datang: tidak ada data tersimpan', () async {
      final db = DbTiruan();
      final cubit = StatusBantuanCubit(ApiTiruan((_, _) => permintaan(), db: db));
      final berjalan = cubit.sinkron();
      await cubit.close();
      await berjalan;
      expect(db.isi, isEmpty);
    });
  });
}
