import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class Api {
  static const base = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8000/api');
  String? token;
  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body}) => _kirim(path, body, body == null ? 'GET' : 'POST');
  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) => _kirim(path, body, 'PUT');
  Future<Map<String, dynamic>> _kirim(String path, Map<String, dynamic>? body, String method) async {
    final headers = {'Accept': 'application/json', 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    final uri = Uri.parse('$base$path');
    http.Response response;
    try {
      response = await (method == 'PUT' ? http.put(uri, headers: headers, body: jsonEncode(body)) : body == null ? http.get(uri, headers: headers) : http.post(uri, headers: headers, body: jsonEncode(body))).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } on Exception {
      throw const ApiException('Tidak dapat terhubung ke server. Periksa Laravel, alamat API, dan jaringan.');
    }
    Map<String, dynamic> result;
    try { result = Map<String, dynamic>.from(jsonDecode(response.body) as Map); }
    catch (_) { throw ApiException('Respons API tidak valid (HTTP ${response.statusCode}). Periksa konfigurasi Laravel.', response.statusCode); }
    if (response.statusCode >= 400) {
      final errors = result['errors'];
      final message = errors is Map && errors.isNotEmpty ? errors.values.map((e) => e is List ? e.join('\n') : e.toString()).join('\n') : result['message']?.toString() ?? 'Permintaan gagal.';
      throw ApiException(response.statusCode == 429 ? 'Terlalu banyak percobaan. Coba lagi dalam satu menit.' : message, response.statusCode);
    }
    return result;
  }
  Future<Map<String,dynamic>> authenticate(String path, Map<String,dynamic> data) async {
    final result = await request(path, body:data);
    token = result['token'] as String;
    try {
      final user = Map<String,dynamic>.from((await request('/auth/me'))['user'] as Map);
      await request('/home/${user['role']}');
      return user;
    } catch (_) { token = null; rethrow; }
  }
  Future<void> logout() async {
    try { await request('/auth/logout',body:{}); }
    on ApiException catch(e) { if(e.status != 401) rethrow; }
    token = null;
  }
}
