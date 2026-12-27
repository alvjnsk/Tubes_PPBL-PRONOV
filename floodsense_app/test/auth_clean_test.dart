import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/modules/auth/auth_page.dart';

class AuthFake extends Api {
  String? requestedPath;
  Map<String, dynamic>? submitted;
  @override
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async {
    if (path == '/regions') return {'regions': ['Braga', 'Bojongsoang']};
    throw const ApiException('Unexpected request');
  }
  @override
  Future<Map<String, dynamic>> authenticate(String path, Map<String, dynamic> data) async {
    requestedPath = path;
    submitted = data;
    return {'id': 1, 'name': 'Pengguna', 'role': 'warga'};
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('login tetap mengirim kredensial dan membuka sesi', (tester) async {
    final api = AuthFake();
    Map<String, dynamic>? loggedIn;
    await tester.pumpWidget(MaterialApp(home: AuthPage(api: api,
      onAuthenticated: (value) => loggedIn = value)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'warga@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'Sandi123');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(api.requestedPath, '/auth/login');
    expect(api.submitted?['identifier'], 'warga@example.test');
    expect(loggedIn?['role'], 'warga');
  });
  testWidgets('halaman daftar masih menyediakan peran dan wilayah', (tester) async {
    final api = AuthFake();
    await tester.pumpWidget(MaterialApp(home: AuthPage(api: api, onAuthenticated: (_) {})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Warga'), findsOneWidget);
    expect(find.text('Relawan'), findsOneWidget);
    expect(find.text('Admin BPBD'), findsOneWidget);
    expect(find.text('Wilayah Domisili Pantauan'), findsOneWidget);
  });
}
