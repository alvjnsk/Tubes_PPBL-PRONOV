import '../../../core/api.dart';
import '../../../core/cubit_data.dart';

const kunciProfilRelawan = 'relawan_profil';

class ProfilRelawanState {
  final Map<String, dynamic>? profil;
  final bool loading, busy, tersimpan, offline;
  final DateTime? waktuSinkron;
  final String? errorMuat, error;
  const ProfilRelawanState({this.profil, this.loading = false, this.busy = false, this.tersimpan = false, this.offline = false, this.waktuSinkron, this.errorMuat, this.error});
}

class ProfilRelawanCubit extends CubitData<ProfilRelawanState> {
  ProfilRelawanCubit(Api api) : super(api, const ProfilRelawanState(loading: true));

  /// Server lebih dulu, bukan cache: isian yang sedang diedit tidak boleh tertimpa hasil sinkron.
  Future<void> muat() async {
    perbarui(const ProfilRelawanState(loading: true));
    try {
      final profil = Map<String, dynamic>.from((await api.request('/relawan/profil'))['data'] as Map);
      perbarui(ProfilRelawanState(profil: profil, waktuSinkron: DateTime.now()));
      await simpanCache(kunciProfilRelawan, profil);
    } on ApiException catch (e) {
      final cache = e.status == 0 ? await bacaCache(kunciProfilRelawan) : null;
      perbarui(cache?.isi is Map
          ? ProfilRelawanState(profil: Map<String, dynamic>.from(cache!.isi as Map), waktuSinkron: cache.waktu, offline: true)
          : ProfilRelawanState(errorMuat: e.message));
    }
  }

  Future<void> simpan(List<String> keahlian, String kecamatan) async {
    final s = state;
    perbarui(ProfilRelawanState(profil: s.profil, busy: true, offline: s.offline, waktuSinkron: s.waktuSinkron));
    try {
      await api.put('/relawan/profil', {'keahlian': keahlian, 'kecamatan': kecamatan});
      perbarui(ProfilRelawanState(profil: s.profil, tersimpan: true));
    } on ApiException catch (e) {
      perbarui(ProfilRelawanState(profil: s.profil, error: e.message, offline: e.status == 0 && s.waktuSinkron != null, waktuSinkron: s.waktuSinkron));
    }
  }

  @override
  Future<void> sinkron() async {
    if (state.errorMuat != null) return muat();
    if (state.offline) perbarui(ProfilRelawanState(profil: state.profil, busy: state.busy, waktuSinkron: state.waktuSinkron));
  }

  @override
  void tandaiOffline() {
    if (state.profil != null) perbarui(ProfilRelawanState(profil: state.profil, busy: state.busy, offline: true, waktuSinkron: state.waktuSinkron));
  }
}
