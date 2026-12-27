import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/main.dart';
import 'bungkus.dart';

void main() {
  testWidgets('aplikasi membuka halaman login', (tester) async {
    // Font bawaan flutter test jauh lebih lebar daripada font di ponsel,
    // sehingga teks dikecilkan agar tidak terbaca sebagai overflow.
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(FloodSenseApp(api: Api(), prefs: await prefTiruan()));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
  });
}
