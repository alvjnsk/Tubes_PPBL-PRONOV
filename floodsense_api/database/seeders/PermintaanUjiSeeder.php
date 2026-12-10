<?php

namespace Database\Seeders;

use App\Models\User;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\RiwayatSensor;
use App\Modules\Assistance\RiwayatStatus;
use App\Modules\Assistance\Sensor;
use Illuminate\Database\Seeder;
use RuntimeException;

class PermintaanUjiSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->environment('production')) {
            throw new RuntimeException('Data uji tidak boleh dijalankan di server rilis.');
        }

        // Pembacaan sensor uji, dicatat ulang setiap dijalankan agar tetap baru.
        foreach (['SNS-GDB-01' => 85, 'SNS-BJS-01' => 20] as $kode => $air) {
            $sensor = Sensor::where('nama_lokasi', 'like', "{$kode}%")->firstOrFail();
            RiwayatSensor::create(['id_sensor' => $sensor->id_sensor, 'ketinggian_air' => $air, 'waktu_catat' => now()]);
        }

        // Skor ditulis langsung (vektor uji SAW). warga1 sengaja tanpa permintaan.
        // [email, orang, rentan, kategori, air, skor, tingkat, menit lalu]
        $contoh = [
            ['warga2@floodsense.test', 5, 'lansia,anak', 'evakuasi', 85, 77, 'Darurat', 3],
            ['warga3@floodsense.test', 3, 'lansia', 'obat', 40, 54, 'Tinggi', 20],
            ['warga4@floodsense.test', 1, null, 'air_bersih', 10, 29, 'Sedang', 1],
        ];

        foreach ($contoh as $i => [$email, $orang, $rentan, $kategori, $air, $skor, $tingkat, $menit]) {
            $warga = User::where('email', $email)->firstOrFail();

            $aktif = PermintaanBantuan::where('id_user', $warga->id)
                ->where('status_bantuan', '!=', PermintaanBantuan::SELESAI)
                ->exists();
            if ($aktif) {
                continue;
            }

            $waktu = now()->subMinutes($menit);
            $permintaan = PermintaanBantuan::create([
                'id_user' => $warga->id,
                'kode_permintaan' => $this->kodeBerikutnya(),
                'jumlah_orang' => $orang,
                'kondisi_rentan' => $rentan,
                'kategori_bantuan' => $kategori,
                'deskripsi' => 'Data uji '.($i + 1),
                'latitude' => -6.95670000,
                'longitude' => 107.69350000,
                'kecamatan' => 'Gedebage',
                'kelurahan' => 'Rancabolang',
                'ketinggian_air' => $air,
                'skor_prioritas' => $skor,
                'tingkat_prioritas' => $tingkat,
                'dibuat_pada' => $waktu,
            ]);

            RiwayatStatus::create([
                'id_bantuan' => $permintaan->id_bantuan,
                'status' => PermintaanBantuan::DITERIMA,
                'dibuat_pada' => $waktu,
            ]);
        }
    }

    // Sementara sampai KodePermintaanService dibuat (PB-06).
    private function kodeBerikutnya(): string
    {
        $awalan = 'FS-'.now()->format('ym').'-';
        $terakhir = PermintaanBantuan::where('kode_permintaan', 'like', "{$awalan}%")->max('kode_permintaan');

        return $awalan.sprintf('%04d', (int) substr((string) $terakhir, -4) + 1);
    }
}
