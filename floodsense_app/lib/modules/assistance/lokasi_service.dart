import 'dart:async';
import 'package:geolocator/geolocator.dart';

// Batas kotak Kota Bandung, sama dengan config/floodsense.php (batas_kota) di backend.
const batasLatMin = -7.05, batasLatMax = -6.82, batasLngMin = 107.50, batasLngMax = 107.76;
bool dalamKotaBandung(double lat, double lng) => lat >= batasLatMin && lat <= batasLatMax && lng >= batasLngMin && lng <= batasLngMax;

enum LokasiGalat { izinDitolak, izinDitolakPermanen, layananMati, waktuHabis, tidakDiketahui }

class LokasiHasil {
  final double? latitude, longitude;
  final LokasiGalat? galat;
  const LokasiHasil.sukses(double this.latitude, double this.longitude) : galat = null;
  const LokasiHasil.gagal(LokasiGalat this.galat) : latitude = null, longitude = null;
  bool get berhasil => galat == null;
  String get pesan => switch (galat) {
        null => 'Lokasi berhasil diambil.',
        LokasiGalat.izinDitolak => 'Izin lokasi ditolak. Izinkan akses lokasi atau isi koordinat secara manual.',
        LokasiGalat.izinDitolakPermanen => 'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi, atau isi koordinat secara manual.',
        LokasiGalat.layananMati => 'Layanan lokasi (GPS) mati. Aktifkan dulu, atau isi koordinat secara manual.',
        LokasiGalat.waktuHabis => 'Lokasi tidak ditemukan tepat waktu. Coba lagi di tempat terbuka atau isi manual.',
        LokasiGalat.tidakDiketahui => 'Tidak dapat mengambil lokasi. Isi koordinat secara manual.',
      };
}

/// Pembungkus geolocator. Di tes, ganti dengan kelas turunan yang mengembalikan LokasiHasil tetap.
class LokasiService {
  const LokasiService();

  Future<LokasiHasil> ambilLokasi() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return const LokasiHasil.gagal(LokasiGalat.layananMati);
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) izin = await Geolocator.requestPermission();
      if (izin == LocationPermission.deniedForever) return const LokasiHasil.gagal(LokasiGalat.izinDitolakPermanen);
      if (izin == LocationPermission.denied || izin == LocationPermission.unableToDetermine) return const LokasiHasil.gagal(LokasiGalat.izinDitolak);
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high)).timeout(const Duration(seconds: 15));
      return LokasiHasil.sukses(p.latitude, p.longitude);
    } on TimeoutException {
      return const LokasiHasil.gagal(LokasiGalat.waktuHabis);
    } on LocationServiceDisabledException {
      return const LokasiHasil.gagal(LokasiGalat.layananMati);
    } on PermissionDeniedException {
      return const LokasiHasil.gagal(LokasiGalat.izinDitolak);
    } catch (_) {
      return const LokasiHasil.gagal(LokasiGalat.tidakDiketahui);
    }
  }
}
