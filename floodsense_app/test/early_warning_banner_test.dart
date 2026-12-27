import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/modules/early_warning/widgets/early_warning_banner.dart';

void main() {
  Widget page(List<Map<String,dynamic>> points, {bool unavailable=false}) =>
    MaterialApp(home: Scaffold(body: SingleChildScrollView(child: EarlyWarningBanner(
      points: points, region: 'Braga', unavailable: unavailable, onDetails: () {}))));
  testWidgets('current danger is prioritized; simulation is labeled', (tester) async {
    await tester.pumpWidget(page([
      {'risk':'Siaga','data_status':'Terkini','name':'Titik A','region':'Braga'},
      {'risk':'Bahaya','data_status':'Terkini','name':'Titik B','region':'Braga',
        'reading': {'simulation':true,'water_cm':150}},
    ]));
    expect(find.text('PERINGATAN BANJIR • BAHAYA'), findsOneWidget);
    expect(find.text('SIMULASI — bukan kondisi aktual.'), findsOneWidget);
  });
  testWidgets('stale or unavailable never becomes safe', (tester) async {
    await tester.pumpWidget(page([{'risk':'Aman','data_status':'Data lama'}]));
    expect(find.text('STATUS RISIKO BELUM TERSEDIA'), findsOneWidget);
    await tester.pumpWidget(page([{'risk':'Aman','data_status':'Terkini'}],unavailable:true));
    expect(find.text('STATUS RISIKO BELUM TERSEDIA'), findsOneWidget);
    expect(find.text('HASIL PEMANTAUAN • AMAN'), findsNothing);
  });
}
