import '../../../core/api.dart';
import '../../../core/cubit_data.dart';

const kunciPermintaan = 'permintaan_saya';

class StatusBantuanState {
  final Map<String, dynamic>? permintaan;
  final bool loading, offline;
  final DateTime? waktuSinkron;
  final String? error;
  const StatusBantuanState({this.permintaan, this.loading = true, this.offline = false, this.waktuSinkron, this.error});
}

class StatusBantuanCubit extends CubitData<StatusBantuanState> {
  StatusBantuanCubit(Api api) : super(api, const StatusBantuanState());

  Map<String, dynamic>? _baca(Object? isi) => isi is Map ? Map<String, dynamic>.from(isi) : null;

  Future<void> buka() async {
    final cache = await bacaCache(kunciPermintaan);
    if (cache != null) perbarui(StatusBantuanState(permintaan: _baca(cache.isi), loading: false, waktuSinkron: cache.waktu));
    await sinkron();
  }

  Future<void> cobaLagi() {
    perbarui(const StatusBantuanState());
    return sinkron();
  }

  @override
  Future<void> sinkron() async {
    try {
      final isi = (await api.request('/permintaan/saya'))['data'];
      perbarui(StatusBantuanState(permintaan: _baca(isi), loading: false, waktuSinkron: DateTime.now()));
      await simpanCache(kunciPermintaan, isi);
    } on ApiException catch (e) {
      final s = state;
      final adaData = s.waktuSinkron != null;
      perbarui(StatusBantuanState(
        permintaan: s.permintaan, loading: false, waktuSinkron: s.waktuSinkron,
        offline: e.status == 0 && adaData, error: e.status == 0 && adaData ? null : e.message,
      ));
    }
  }

  @override
  void tandaiOffline() {
    if (state.waktuSinkron == null) return;
    perbarui(StatusBantuanState(permintaan: state.permintaan, loading: false, waktuSinkron: state.waktuSinkron, offline: true));
  }
}
