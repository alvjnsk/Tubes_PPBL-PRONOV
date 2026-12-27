import 'package:flutter_bloc/flutter_bloc.dart';
import 'api.dart';
import 'pref_service.dart';

class SesiState {
  final Map<String, dynamic>? user;
  final bool sedangKeluar;
  final String? pesan;
  const SesiState({this.user, this.sedangKeluar = false, this.pesan});
}

class SesiCubit extends Cubit<SesiState> {
  final Api api;
  final PrefService prefs;

  SesiCubit(this.api, this.prefs) : super(SesiState(user: prefs.token == null ? null : prefs.user)) {
    api.token = state.user == null ? null : prefs.token;
    api.onUnauthorized = sesiHabis;
  }

  /// Sesi tersimpan langsung dipakai supaya aplikasi bisa dibuka offline, lalu dicek ke server.
  Future<void> periksa() async {
    if (state.user == null) return;
    final token = api.token;
    try {
      final user = Map<String, dynamic>.from((await api.request('/auth/me'))['user'] as Map);
      if (isClosed || state.user == null || api.token != token) return;
      emit(SesiState(user: user, sedangKeluar: state.sedangKeluar));
      await prefs.saveUser(user);
    } on ApiException {
      // 401 ditangani onUnauthorized; selain itu tetap memakai sesi tersimpan.
    }
  }

  Future<void> masuk(Map<String, dynamic> user) async {
    await api.db?.clear();
    await prefs.saveSession(api.token!, user);
    emit(SesiState(user: user));
  }

  Future<void> keluar() async {
    if (state.sedangKeluar) return;
    emit(SesiState(user: state.user, sedangKeluar: true));
    try {
      await api.logout();
    } on ApiException {
      // Tanpa jaringan pun sesi di perangkat tetap dihapus.
    }
    await _hapusSesi();
    emit(const SesiState());
  }

  Future<void> sesiHabis() async {
    if (state.user == null || state.sedangKeluar) return;
    emit(const SesiState(pesan: 'Sesi berakhir. Silakan masuk lagi.'));
    await _hapusSesi();
  }

  Future<void> _hapusSesi() async {
    api.token = null;
    await prefs.clearSession();
    await api.db?.clear();
  }
}
