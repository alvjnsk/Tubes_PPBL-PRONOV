import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Salinan data server di SQLite: satu baris per sumber data, isinya JSON dari API.
class LocalDb {
  Database? _db;

  Future<Database> get _database async => _db ??= await openDatabase(
    join(await getDatabasesPath(), 'floodsense.db'),
    version: 1,
    onCreate: (db, _) => db.execute(
      'CREATE TABLE cache (key TEXT PRIMARY KEY, json TEXT NOT NULL, synced_at TEXT NOT NULL)',
    ),
  );

  Future<void> save(String key, String json) async {
    await (await _database).insert('cache', {
      'key': key,
      'json': json,
      'synced_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<({String json, DateTime syncedAt})?> read(String key) async {
    final rows = await (await _database).query('cache', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return (json: rows.first['json'] as String, syncedAt: DateTime.parse(rows.first['synced_at'] as String));
  }

  Future<void> delete(String key) async {
    await (await _database).delete('cache', where: 'key = ?', whereArgs: [key]);
  }

  /// Dipanggil saat sesi berakhir: data warga tidak boleh tersisa di HP.
  Future<void> clear() async {
    await (await _database).delete('cache');
  }
}
