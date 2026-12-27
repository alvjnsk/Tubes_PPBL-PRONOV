import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema dan data pengguna di SharedPreferences; token di penyimpanan terenkripsi.
class PrefService {
  static const _tokenKey = 'token', _userKey = 'user', _themeKey = 'theme_mode';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;
  String? _token;

  PrefService._(this._prefs, this._secure);

  static Future<PrefService> buka(SharedPreferences prefs, FlutterSecureStorage secure) async {
    final service = PrefService._(prefs, secure);
    try {
      service._token = await secure.read(key: _tokenKey);
    } on PlatformException {
      service._token = null; // Keystore rusak (mis. setelah restore): masuk ulang.
    }
    return service;
  }

  String? get token => _token;
  String? get themeMode => _prefs.getString(_themeKey);

  Map<String, dynamic>? get user {
    final raw = _prefs.getString(_userKey);
    return raw == null ? null : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> saveTheme(String mode) => _prefs.setString(_themeKey, mode);
  Future<void> saveUser(Map<String, dynamic> user) => _prefs.setString(_userKey, jsonEncode(user));

  Future<void> saveSession(String token, Map<String, dynamic> user) async {
    _token = token;
    await _secure.write(key: _tokenKey, value: token);
    await saveUser(user);
  }

  /// Tema dan email yang diingat sengaja tidak ikut dihapus.
  Future<void> clearSession() async {
    _token = null;
    await _secure.delete(key: _tokenKey);
    await _prefs.remove(_userKey);
  }
}
