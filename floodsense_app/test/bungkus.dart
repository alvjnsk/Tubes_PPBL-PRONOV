import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/koneksi_cubit.dart';
import 'package:floodsense_app/core/local_db.dart';
import 'package:floodsense_app/core/pref_service.dart';
import 'package:floodsense_app/core/theme.dart';
import 'package:floodsense_app/core/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengganti SQLite di tes: isi cache disimpan di memori.
class DbTiruan extends LocalDb {
  final Map<String, ({String json, DateTime syncedAt})> isi = {};
  @override Future<void> save(String key, String json) async => isi[key] = (json: json, syncedAt: DateTime(2026, 12, 24, 8, 30));
  @override Future<({String json, DateTime syncedAt})?> read(String key) async => isi[key];
  @override Future<void> delete(String key) async => isi.remove(key);
  @override Future<void> clear() async => isi.clear();
}

class KoneksiTiruan extends KoneksiCubit {
  void ubah(bool online) => emit(online);
}

Future<PrefService> prefTiruan({Map<String, Object> prefs = const {}, String? token}) async {
  SharedPreferences.setMockInitialValues(prefs);
  FlutterSecureStorage.setMockInitialValues({'token': ?token});
  return PrefService.buka(await SharedPreferences.getInstance(), const FlutterSecureStorage());
}

/// Menampilkan satu halaman dengan provider yang di aplikasi disediakan main.dart.
Future<void> pasang(WidgetTester t, Widget halaman, {KoneksiCubit? koneksi}) async {
  final prefs = await prefTiruan();
  await t.pumpWidget(MultiBlocProvider(
    providers: [BlocProvider(create: (_) => ThemeCubit(prefs)), BlocProvider(create: (_) => koneksi ?? KoneksiCubit())],
    child: BlocBuilder<ThemeCubit, ThemeMode>(builder: (_, mode) => MaterialApp(theme: floodTheme(), darkTheme: floodTheme(Brightness.dark), themeMode: mode, home: halaman)),
  ));
}
