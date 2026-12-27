import 'package:floodsense_app/modules/assistance/lokasi_service.dart';

/// Pengganti LokasiService di tes: hasil ditentukan tes, jumlah panggilan dihitung.
class LokasiTiruan extends LokasiService {
  final Future<LokasiHasil> Function() hasil;
  int dipanggil = 0;
  LokasiTiruan(this.hasil);
  LokasiTiruan.sukses([double lat = -6.95, double lng = 107.65]) : hasil = (() async => LokasiHasil.sukses(lat, lng));
  LokasiTiruan.gagal([LokasiGalat galat = LokasiGalat.izinDitolak]) : hasil = (() async => LokasiHasil.gagal(galat));
  @override Future<LokasiHasil> ambilLokasi() { dipanggil++; return hasil(); }
}
