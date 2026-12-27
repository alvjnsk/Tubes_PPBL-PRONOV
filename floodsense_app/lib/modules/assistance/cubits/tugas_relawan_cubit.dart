import 'package:latlong2/latlong.dart';
import '../../../core/api.dart';
import '../../../core/cubit_data.dart';
import '../lokasi_service.dart';
import '../peta_bantuan.dart' show titikDari;
import 'profil_relawan_cubit.dart' show kunciProfilRelawan;

class TugasRelawanState {
  final Map<String, dynamic>? ketersediaan;
  final List<Map<String, dynamic>>? tugas; // null = belum pernah berhasil dimuat
  final String? errorKet, errorDaftar, errorLokasi, sibukLokasi, pesan;
  final bool loading, profilBelumLengkap, gpsGagal, offline;
  final LatLng? posisiBaru; // titik yang baru disimpan; menang atas data server sampai halaman ditutup
  final DateTime? waktuLokasi, waktuSinkron;
  final Set<int> proses;

  const TugasRelawanState({
    this.ketersediaan, this.tugas, this.errorKet, this.errorDaftar, this.errorLokasi, this.sibukLokasi, this.pesan, this.loading = true,
    this.profilBelumLengkap = false, this.gpsGagal = false, this.offline = false, this.posisiBaru, this.waktuLokasi, this.waktuSinkron, this.proses = const {},
  });

  bool get bertugas => ketersediaan?['status_ketersediaan'] == 'Bertugas';
  LatLng? get posisiServer => titikDari(ketersediaan?['latitude_terkini'], ketersediaan?['longitude_terkini']);
  LatLng? get posisi => posisiBaru ?? posisiServer;

  /// Nilai yang bisa dikosongkan dikirim lewat fungsi; pesan kembali kosong supaya hanya tampil sekali.
  TugasRelawanState copyWith({
    Map<String, dynamic>? ketersediaan, List<Map<String, dynamic>>? tugas, String? Function()? errorKet, String? Function()? errorDaftar,
    String? Function()? errorLokasi, String? Function()? sibukLokasi, String? pesan, bool? loading, bool? profilBelumLengkap, bool? gpsGagal,
    bool? offline, LatLng? posisiBaru, DateTime? waktuLokasi, DateTime? waktuSinkron, Set<int>? proses,
  }) => TugasRelawanState(
    ketersediaan: ketersediaan ?? this.ketersediaan, tugas: tugas ?? this.tugas,
    errorKet: errorKet == null ? this.errorKet : errorKet(), errorDaftar: errorDaftar == null ? this.errorDaftar : errorDaftar(),
    errorLokasi: errorLokasi == null ? this.errorLokasi : errorLokasi(), sibukLokasi: sibukLokasi == null ? this.sibukLokasi : sibukLokasi(),
    pesan: pesan, loading: loading ?? this.loading, profilBelumLengkap: profilBelumLengkap ?? this.profilBelumLengkap,
    gpsGagal: gpsGagal ?? this.gpsGagal, offline: offline ?? this.offline, posisiBaru: posisiBaru ?? this.posisiBaru,
    waktuLokasi: waktuLokasi ?? this.waktuLokasi, waktuSinkron: waktuSinkron ?? this.waktuSinkron, proses: proses ?? this.proses,
  );
}

class TugasRelawanCubit extends CubitData<TugasRelawanState> {
  static const _kunciKet = 'relawan_ketersediaan', _kunciTugas = 'penugasan';
  final LokasiService lokasi;
  final DateTime Function() sekarang;
  bool _otomatisDicoba = false;

  TugasRelawanCubit(Api api, {required this.lokasi, this.sekarang = DateTime.now}) : super(api, const TugasRelawanState());

  String _pesan(ApiException e) => switch (e.status) { 401 => 'Sesi berakhir. Silakan masuk lagi.', 403 when e.message.isEmpty => 'Akun ini tidak memiliki akses relawan.', _ => e.message };
  List<Map<String, dynamic>> _baca(Object? d) => [for (final e in (d as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
  bool _belumLengkap(Object? profil) => profil is Map && profil['profil_lengkap'] == false;

  Future<void> buka() async {
    final ket = await bacaCache(_kunciKet), tugas = await bacaCache(_kunciTugas), profil = await bacaCache(kunciProfilRelawan);
    if (ket?.isi is Map && tugas != null) {
      perbarui(state.copyWith(
        ketersediaan: Map<String, dynamic>.from(ket!.isi as Map), tugas: _baca(tugas.isi), profilBelumLengkap: _belumLengkap(profil?.isi),
        loading: false, waktuSinkron: tugas.waktu,
      ));
    }
    await sinkron();
  }

  Future<void> muatUlang() {
    perbarui(state.copyWith(loading: true));
    return sinkron();
  }

  /// Memuat kartu lokasi dan daftar penugasan; kegagalan salah satunya tidak membatalkan yang lain.
  @override
  Future<void> sinkron() async {
    ApiException? galatKet, galatDaftar;
    Map<String, dynamic>? ket;
    List<Map<String, dynamic>>? daftar;
    bool? belumLengkap;
    try {
      final isi = (await api.request('/relawan/ketersediaan'))['data'];
      ket = isi is Map ? Map<String, dynamic>.from(isi) : null;
      await simpanCache(_kunciKet, ket);
    } on ApiException catch (e) { galatKet = e; }
    try {
      daftar = _baca((await api.request('/penugasan'))['data']);
      await simpanCache(_kunciTugas, daftar);
    } on ApiException catch (e) { galatDaftar = e; }
    // Gagal memuat profil tidak menghalangi layar; peringatan memakai nilai terakhir.
    try {
      final profil = (await api.request('/relawan/profil'))['data'];
      belumLengkap = _belumLengkap(profil);
      await simpanCache(kunciProfilRelawan, profil);
    } on ApiException { /* error server sudah tampil di kartu lain */ }

    final ketTersimpan = galatKet?.status == 0 && state.ketersediaan != null;
    final daftarTersimpan = galatDaftar?.status == 0 && state.tugas != null;
    perbarui(state.copyWith(
      ketersediaan: ket, tugas: daftar, profilBelumLengkap: belumLengkap, loading: false,
      errorKet: () => galatKet == null || ketTersimpan ? null : _pesan(galatKet),
      errorDaftar: () => galatDaftar == null || daftarTersimpan ? null : _pesan(galatDaftar),
      offline: ketTersimpan || daftarTersimpan, waktuSinkron: daftar == null ? null : DateTime.now(),
    ));
    if (!_otomatisDicoba && ket != null) {
      _otomatisDicoba = true;
      if (!state.bertugas) await perbaruiLokasi();
    }
  }

  static String _pesanGps(LokasiGalat g) => switch (g) {
        LokasiGalat.izinDitolak => 'Izin lokasi ditolak. Izinkan akses lokasi, atau pilih lokasi di peta.',
        LokasiGalat.izinDitolakPermanen => 'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi, atau pilih lokasi di peta.',
        LokasiGalat.layananMati => 'GPS mati. Aktifkan GPS, atau pilih lokasi di peta.',
        LokasiGalat.waktuHabis => 'Lokasi tidak ditemukan tepat waktu. Coba lagi, atau pilih lokasi di peta.',
        LokasiGalat.tidakDiketahui => 'Tidak dapat mengambil lokasi. Coba lagi, atau pilih lokasi di peta.',
      };

  /// Ambil GPS lalu simpan. Dipakai saat halaman dibuka dan tombol Perbarui lokasi.
  Future<void> perbaruiLokasi() async {
    if (isClosed || state.sibukLokasi != null || state.bertugas) return;
    perbarui(state.copyWith(sibukLokasi: () => 'Mengambil lokasi...', errorLokasi: () => null));
    LokasiHasil hasil;
    try { hasil = await lokasi.ambilLokasi(); } catch (_) { hasil = const LokasiHasil.gagal(LokasiGalat.tidakDiketahui); }
    if (isClosed) return;
    final galat = !hasil.berhasil ? _pesanGps(hasil.galat!) : !dalamKotaBandung(hasil.latitude!, hasil.longitude!) ? 'Lokasi Anda di luar Kota Bandung. Pilih lokasi di peta.' : null;
    if (galat != null) return perbarui(state.copyWith(sibukLokasi: () => null, gpsGagal: true, errorLokasi: () => galat));
    await simpanLokasi(LatLng(hasil.latitude!, hasil.longitude!));
  }

  // Status diatur sistem (Bertugas saat menerima tugas, Tersedia saat selesai). Menyimpan lokasi
  // mengirim "Tersedia" karena itu syarat agar relawan bisa dicocokkan.
  Future<void> simpanLokasi(LatLng titik) async {
    perbarui(state.copyWith(sibukLokasi: () => 'Menyimpan lokasi...', errorLokasi: () => null));
    try {
      await api.put('/relawan/ketersediaan', {'status_ketersediaan': 'Tersedia', 'latitude_terkini': titik.latitude, 'longitude_terkini': titik.longitude});
      perbarui(state.copyWith(posisiBaru: titik, waktuLokasi: sekarang(), gpsGagal: false));
      await sinkron();
    } on ApiException catch (e) {
      perbarui(state.copyWith(errorLokasi: () => _pesan(e)));
      if (e.status == 409) await sinkron();
    }
    perbarui(state.copyWith(sibukLokasi: () => null));
  }

  Future<void> aksi(Map<String, dynamic> t, String path, String sukses) async {
    final id = (t['id_penugasan'] as num).toInt();
    if (state.proses.contains(id)) return;
    perbarui(state.copyWith(proses: {...state.proses, id}));
    try {
      await api.request('/penugasan/$id/$path', body: {});
      perbarui(state.copyWith(pesan: sukses));
    } on ApiException catch (e) {
      perbarui(state.copyWith(pesan: e.status == 409 ? '${e.message} Daftar dimuat ulang.' : e.status == 404 ? 'Penugasan tidak ditemukan. Daftar dimuat ulang.' : _pesan(e)));
    }
    await sinkron();
    perbarui(state.copyWith(proses: {...state.proses}..remove(id)));
  }

  @override
  void tandaiOffline() {
    if (state.tugas != null) perbarui(state.copyWith(loading: false, offline: true));
  }
}
