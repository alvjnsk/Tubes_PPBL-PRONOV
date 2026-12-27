import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floodsense_app/core/api.dart';
import 'package:floodsense_app/modules/profile/volunteer_notifications_page.dart';

class AlertApi extends Api {
  final List<String> calls = [];
  bool read = false;
  @override
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body, String? method}) async {
    calls.add(path);
    if (path == '/relawan/peringatan/17/read' && body != null) {
      read = true;
      return {'message': 'ok'};
    }
    if (path == '/relawan/peringatan' && body == null) {
      return {'alerts': [{'id': 17, 'risk': 'Siaga', 'message': 'Informasi uji',
        'region': 'Braga', 'simulation': true, 'active': true,
        'read_at': read ? '2026-12-01' : null}]};
    }
    throw const ApiException('Unexpected request');
  }
}

void main() {
  testWidgets('notifikasi relawan menampilkan data dan dapat ditandai dibaca', (tester) async {
    final api = AlertApi();
    await tester.pumpWidget(MaterialApp(home: VolunteerNotificationsPage(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('Informasi uji'), findsOneWidget);
    expect(find.text('SIMULASI'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsOneWidget);
    await tester.tap(find.text('Tandai dibaca'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('/relawan/peringatan/17/read'));
    expect(find.text('Belum dibaca'), findsNothing);
  });
}
