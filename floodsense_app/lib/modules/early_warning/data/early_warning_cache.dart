import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/api.dart';

typedef Data = Map<String, dynamic>;

/// Device/browser storage. Only non-personal monitoring fields are cached.
/// Reports, photos, alert read status, passwords and tokens are never cached.
class EarlyWarningCache {
  static Future<Box<String>>? _opening;
  final String key;
  final Box<String>? box;
  EarlyWarningCache(Data user, {this.box})
      : key = 'v1:${Api.base}:${user['role']}:${user['id']}';

  static Future<Box<String>> _box() async {
    try {
      return await (_opening ??= _open());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  static Future<Box<String>> _open() async {
    await Hive.initFlutter();
    return Hive.openBox<String>('calista_monitoring_v1');
  }

  Future<void> save(List<Data> points, List<String> regions) async {
    final safe = points.map((p) {
      final reading = p['reading'];
      return <String, dynamic>{
        for (final k in ['id','name','region','lat','lng','description','guidance'])
          k: p[k],
        'data_status': 'Cache lokal (bukan terkini)',
        'risk': null,
        if (reading is Map) 'reading': {
          for (final k in ['water_cm','rain_mm','source','observed_at','simulation'])
            k: reading[k],
        },
      };
    }).toList();
    await (box ?? await _box()).put(key, jsonEncode({
      'saved_at': DateTime.now().toUtc().toIso8601String(),
      'points': safe, 'regions': regions,
    }));
  }

  Future<Data?> read() async {
    final raw = (box ?? await _box()).get(key);
    return raw == null ? null : Map<String,dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> clear() async => (box ?? await _box()).delete(key);
}
