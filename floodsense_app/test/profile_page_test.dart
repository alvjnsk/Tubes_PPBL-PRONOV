import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/modules/profile/profile_page.dart';

class ProfileApi extends Api {
  final bool fail;
  ProfileApi({this.fail = false});
  @override
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async {
    if (fail) throw const ApiException('Offline');
    if (path != '/auth/me') throw const ApiException('Unexpected request');
    return {'user': {'name': 'Nadia', 'email': 'nadia@example.test',
      'phone': '+6281234567890', 'region': 'Braga', 'role': 'warga'}};
  }
}

void main() {
  testWidgets('profil menampilkan data terbaru dari akun', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProfilePage(api: ProfileApi(),
      user: const {'role': 'warga', 'name': 'Nama awal'})));
    await tester.pumpAndSettle();
    expect(find.text('Nadia'), findsWidgets);
    expect(find.text('nadia@example.test'), findsOneWidget);
    expect(find.text('Braga'), findsOneWidget);
  });
  testWidgets('profil menampilkan data sesi saat API gagal', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ProfilePage(api: ProfileApi(fail: true),
      user: const {'role': 'admin', 'name': 'Admin lokal'})));
    await tester.pumpAndSettle();
    expect(find.text('Admin lokal'), findsWidgets);
    expect(find.textContaining('Profil terbaru belum dapat dimuat'), findsOneWidget);
  });
}
