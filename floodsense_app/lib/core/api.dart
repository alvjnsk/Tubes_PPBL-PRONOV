import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'local_db.dart';

typedef JsonMap = Map<String, dynamic>;

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
  final LocalDb? db; // null di web, karena sqflite tidak mendukungnya
  final http.Client _client;
  Api({this.db, http.Client? client}) : _client = client ?? http.Client();
  String? token;
  void Function()? onUnauthorized;

  Future<JsonMap> put(String path, JsonMap body) =>
      request(path, body: body, method: 'PUT');

  Future<JsonMap> request(
    String path, {
    JsonMap? body,
    String? method,
  }) async {
    final effectiveMethod = (method ?? (body == null ? 'GET' : 'POST')).toUpperCase();
    final tokenKirim = token;
    final headers = {
      'Accept': 'application/json',
      if (effectiveMethod != 'GET') 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse('$base$path');
    http.Response response;
    try {
      if (effectiveMethod == 'DELETE') {
        response = await _client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      } else if (effectiveMethod == 'PUT') {
        response = await _client.put(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 15));
      } else if (effectiveMethod == 'PATCH') {
        response = await _client.patch(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 15));
      } else if (effectiveMethod == 'POST') {
        response = await _client
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 15));
      } else if (effectiveMethod == 'GET') {
        response = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      } else {
        throw ArgumentError('HTTP method tidak didukung: $effectiveMethod');
      }
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } on Exception {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa Laravel, alamat API, dan jaringan.');
    }

    JsonMap result;
    try {
      result = JsonMap.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw ApiException(
        'Respons API tidak valid (HTTP ${response.statusCode}). Periksa konfigurasi Laravel.',
        response.statusCode,
      );
    }

    if (response.statusCode >= 400) {
      if (response.statusCode == 401 && tokenKirim != null && tokenKirim == token) onUnauthorized?.call();
      final errors = result['errors'];
      final message = errors is Map && errors.isNotEmpty
          ? errors.values
              .map((e) => e is List ? e.join('\n') : e.toString())
              .join('\n')
          : result['message']?.toString() ?? 'Permintaan gagal.';
      throw ApiException(
        response.statusCode == 429
            ? 'Terlalu banyak percobaan. Coba lagi dalam satu menit.'
            : message,
        response.statusCode,
      );
    }
    return result;
  }

  Future<JsonMap> authenticate(String path, JsonMap data) async {
    final result = await request(path, body: data);
    token = result['token'] as String;
    try {
      final user = JsonMap.from((await request('/auth/me'))['user'] as Map);
      await request('/home/${user['role']}');
      return user;
    } catch (_) {
      token = null;
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await request('/auth/logout', body: {});
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
    }
    token = null;
  }
}
