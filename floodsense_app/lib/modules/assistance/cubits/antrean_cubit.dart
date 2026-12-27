import '../../../core/api.dart';
import '../../../core/cubit_data.dart';

class AntreanState {
  final List<Map<String, dynamic>> items;
  final Set<int> proses;
  final bool loading, memuatLagi, offline;
  final int halaman, halamanAkhir;
  final DateTime? waktuSinkron;
  final String? error, pesan;

  const AntreanState({
    this.items = const [], this.proses = const {}, this.loading = true, this.memuatLagi = false, this.offline = false,
    this.halaman = 1, this.halamanAkhir = 1, this.waktuSinkron, this.error, this.pesan,
  });

  /// error dan pesan kembali kosong jika tidak diisi, supaya pesan hanya tampil sekali.
  AntreanState copyWith({
    List<Map<String, dynamic>>? items, Set<int>? proses, bool? loading, bool? memuatLagi, bool? offline,
    int? halaman, int? halamanAkhir, DateTime? waktuSinkron, String? error, String? pesan,
  }) => AntreanState(
    items: items ?? this.items, proses: proses ?? this.proses, loading: loading ?? this.loading,
    memuatLagi: memuatLagi ?? this.memuatLagi, offline: offline ?? this.offline, halaman: halaman ?? this.halaman,
    halamanAkhir: halamanAkhir ?? this.halamanAkhir, waktuSinkron: waktuSinkron ?? this.waktuSinkron, error: error, pesan: pesan,
  );
}

class AntreanCubit extends CubitData<AntreanState> {
  static const _kunci = 'antrean';
  AntreanCubit(Api api) : super(api, const AntreanState());

  List<Map<String, dynamic>> _baca(Object? d) => [for (final e in (d as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
  String _pesan(ApiException e) => switch (e.status) { 401 => 'Sesi berakhir. Silakan masuk lagi.', 403 => 'Akun ini tidak memiliki akses admin.', _ => e.message };

  Future<void> buka() async {
    final cache = await bacaCache(_kunci);
    if (cache != null) perbarui(state.copyWith(items: _baca(cache.isi), loading: false, waktuSinkron: cache.waktu));
    await sinkron();
  }

  Future<void> muatUlang() {
    perbarui(state.copyWith(loading: true));
    return sinkron();
  }

  @override
  Future<void> sinkron() async {
    try {
      final r = await api.request('/permintaan/antrean');
      final meta = r['meta'] is Map ? r['meta'] as Map : const {};
      final items = _baca(r['data']);
      perbarui(state.copyWith(items: items, halaman: 1, halamanAkhir: (meta['last_page'] as num?)?.toInt() ?? 1, loading: false, offline: false, waktuSinkron: DateTime.now()));
      await simpanCache(_kunci, items);
    } on ApiException catch (e) {
      final pakaiTersimpan = e.status == 0 && state.waktuSinkron != null;
      perbarui(state.copyWith(loading: false, offline: pakaiTersimpan, error: pakaiTersimpan ? null : _pesan(e)));
    }
  }

  Future<void> muatBerikut() async {
    perbarui(state.copyWith(memuatLagi: true));
    try {
      final r = await api.request('/permintaan/antrean?page=${state.halaman + 1}');
      final ada = state.items.map((e) => e['id_bantuan']).toSet();
      perbarui(state.copyWith(items: [...state.items, ..._baca(r['data']).where((e) => !ada.contains(e['id_bantuan']))], halaman: state.halaman + 1, memuatLagi: false));
    } on ApiException catch (e) {
      perbarui(state.copyWith(memuatLagi: false, pesan: _pesan(e)));
    }
  }

  Future<void> verifikasi(Map<String, dynamic> p) => _aksi(p, 'verifikasi', {}, 'Permintaan diverifikasi:');
  Future<void> tolak(Map<String, dynamic> p, String alasan) => _aksi(p, 'tolak', {'alasan': alasan}, 'Permintaan ditolak:');

  /// Menjalankan aksi pada satu kartu; tombol kartu nonaktif selama request berjalan.
  Future<void> _aksi(Map<String, dynamic> p, String path, Map<String, dynamic> body, String sukses) async {
    final id = (p['id_bantuan'] as num).toInt();
    if (state.proses.contains(id)) return;
    perbarui(state.copyWith(proses: {...state.proses, id}));
    try {
      await api.request('/permintaan/$id/$path', body: body);
      final sisa = state.items.where((e) => e['id_bantuan'] != p['id_bantuan']).toList();
      perbarui(state.copyWith(proses: {...state.proses}..remove(id), items: sisa, offline: false, pesan: '$sukses ${p['kode_permintaan']}.'));
      await simpanCache(_kunci, sisa);
    } on ApiException catch (e) {
      // Status sudah berubah (diproses admin lain) atau data hilang: tampilkan pesan lalu segarkan daftar.
      final basi = e.status == 409 || e.status == 404 || e.status == 422;
      final pesan = switch (e.status) {
        404 => 'Permintaan tidak ditemukan. Daftar dimuat ulang.',
        409 => 'Permintaan ${p['kode_permintaan']} sudah diproses admin lain. Daftar dimuat ulang.',
        _ => _pesan(e),
      };
      perbarui(state.copyWith(proses: {...state.proses}..remove(id), offline: e.status == 0 ? true : null, pesan: pesan));
      if (basi) await sinkron();
    }
  }

  @override
  void tandaiOffline() {
    if (state.waktuSinkron != null) perbarui(state.copyWith(loading: false, offline: true));
  }
}
