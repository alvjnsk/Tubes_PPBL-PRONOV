import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/api.dart';
import 'status_bantuan_cubit.dart' show kunciPermintaan;

enum HasilAjukan { terkirim, sudahAda }

class AjukanPermintaanState {
  final bool busy;
  final String? error, kodeAktif;
  final HasilAjukan? hasil;
  const AjukanPermintaanState({this.busy = false, this.error, this.kodeAktif, this.hasil});
}

class AjukanPermintaanCubit extends Cubit<AjukanPermintaanState> {
  final Api api;
  AjukanPermintaanCubit(this.api) : super(const AjukanPermintaanState());

  Future<void> kirim(Map<String, dynamic> body) async {
    if (state.busy) return;
    emit(const AjukanPermintaanState(busy: true));
    AjukanPermintaanState hasil;
    try {
      await api.request('/permintaan', body: body);
      // Salinan lama berisi permintaan sebelumnya, jangan sampai tampil sebagai yang baru.
      await api.db?.delete(kunciPermintaan);
      hasil = const AjukanPermintaanState(hasil: HasilAjukan.terkirim);
    } on ApiException catch (e) {
      hasil = e.status == 409
          ? AjukanPermintaanState(error: e.message, kodeAktif: await _kodeAktif(), hasil: HasilAjukan.sudahAda)
          : AjukanPermintaanState(error: e.message);
    }
    if (!isClosed) emit(hasil);
  }

  // Api tidak meneruskan data error, jadi kode permintaan aktif diambil dari /permintaan/saya.
  Future<String?> _kodeAktif() async {
    try {
      return ((await api.request('/permintaan/saya'))['data'] as Map?)?['kode_permintaan']?.toString();
    } on ApiException {
      return null; // pesan server tetap tampil
    }
  }
}
