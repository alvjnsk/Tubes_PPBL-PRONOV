import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/core/api.dart';
import '../lib/modules/early_warning/data/early_warning_cache.dart';
import '../lib/modules/early_warning/state/calista_theme.dart';
import '../lib/modules/early_warning/state/early_warning_state.dart';

class FakeApi extends Api {
  int? failure;
  @override
  Future<Data> request(String path, {Data? body, String? method}) async {
    if (failure != null) throw ApiException('Uji kegagalan', failure!);
    if (path.endsWith('/points')) {
      return {'points': [
        {'id': 1, 'name': 'Titik demo', 'region': 'Braga', 'lat': -6.9,
         'lng': 107.6, 'data_status': 'Terkini', 'risk': 'Bahaya',
         'private_field': 'not cached', 'reading': {'water_cm': 150, 'simulation': true}}
      ]};
    }
    if (path.endsWith('/alerts')) return {'alerts': [{'id': 2}]};
    if (path.endsWith('/reports')) return {'reports': [{'id': 3, 'description': 'private'}]};
    if (path == '/regions') return {'regions': ['Braga','Dago']};
    throw StateError('Unexpected path: $path');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('theme survives a new controller', () async {
    final first = CalistaThemeController();
    await first.restore();
    expect(first.dark, false);
    expect(await first.toggle(), true);
    expect(first.dark, true);
    await first.close();
    final second = CalistaThemeController();
    await second.restore();
    expect(second.dark, true);
    expect(await second.toggle(), true);
    expect(second.dark, false);
    await second.close();
  });

  test('Hive holds historical points only; Cubit reload and auth failure', () async {
    final temp = await Directory.systemTemp.createTemp('calista_test_');
    Hive.init(temp.path);
    final box = await Hive.openBox<String>('test_ew');
    final api = FakeApi();
    final user = <String,dynamic>{'id': 9, 'role': 'warga', 'region': 'Braga'};
    final cache = EarlyWarningCache(user, box: box);
    final controller = EarlyWarningCubit(api: api, user: user, admin: false, storage: cache);
    addTearDown(() async {
      await controller.close();
      await Hive.close();
      await temp.delete(recursive: true);
    });
    await controller.start();
    expect(controller.state.points.single['risk'], 'Bahaya');
    expect(controller.state.reports, hasLength(1));
    expect(controller.cached, false);
    await controller.selectRegion('Dago');
    expect((await SharedPreferences.getInstance()).getString(controller.regionKey), 'Dago');
    final stored = (await cache.read())!;
    final point = (stored['points'] as List).single as Map;
    expect(point['risk'], isNull);
    expect(point.containsKey('private_field'), false);
    expect(stored.containsKey('reports'), false);
    expect(await EarlyWarningCache({'id': 10, 'role':'warga'}, box:box).read(), isNull);
    api.failure = 0;
    await controller.load();
    expect(controller.state.cached, true);
    expect(controller.points.single['risk'], isNull);
    expect(controller.points.single['data_status'], 'Cache lokal (bukan terkini)');
    expect(controller.reports, isEmpty);
    expect(controller.alerts, isEmpty);
    api.failure = 401;
    await controller.load();
    expect(controller.cached, false);
    expect(controller.points, isEmpty);
    api.failure = null;
    await controller.load();
    expect(controller.error, isNull);
    expect(controller.state.points.single['risk'], 'Bahaya');
  });
}
