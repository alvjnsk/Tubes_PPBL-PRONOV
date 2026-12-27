<?php

namespace Database\Seeders;

use App\Modules\Assistance\ProfilRelawan;
use Illuminate\Database\Seeder;
use RuntimeException;

class RelawanUjiSeeder extends Seeder
{
    use BuatAkunUji;

    // Lokasi permintaan uji (Gedebage): -6.9567, 107.6935. Selisih lintang 0.018 = 2 km.
    // [nama, keahlian, kecamatan, status, lintang, bujur]
    private const RELAWAN = [
        ['Arkan Pratama', 'evakuasi', 'Gedebage', 'Tersedia', -6.93870000, 107.69350000],
        ['Bunga Lestari', 'makanan,obat', 'Antapani', 'Tersedia', -6.89370000, 107.69350000],
        ['Candra Wijaya', 'evakuasi,penyelamatan', 'Gedebage', 'Tidak Tersedia', -6.95200000, 107.69000000],
        ['Dewi Anggraini', 'penyelamatan,evakuasi', 'Rancasari', 'Tersedia', -6.95300000, 107.67200000],
        ['Eko Saputra', 'makanan,air_bersih', 'Buahbatu', 'Tersedia', -6.94800000, 107.65300000],
        ['Fitri Handayani', 'obat', 'Arcamanik', 'Tidak Tersedia', -6.91900000, 107.67800000],
        ['Gilang Ramadhan', 'air_bersih', 'Kiaracondong', 'Tersedia', -6.92600000, 107.64700000],
        ['Hana Safitri', 'makanan', 'Coblong', 'Tidak Tersedia', -6.88500000, 107.61300000],
        ['Irfan Maulana', 'evakuasi,makanan', 'Panyileukan', 'Tersedia', -6.93500000, 107.70700000],
        ['Jihan Aulia', 'obat,air_bersih', 'Bandung Kidul', 'Tersedia', -6.95500000, 107.63000000],
    ];

    public function run(): void
    {
        if (app()->environment('production')) {
            throw new RuntimeException('Data uji tidak boleh dijalankan di server rilis.');
        }

        foreach (self::RELAWAN as $i => [$nama, $keahlian, $kecamatan, $status, $lat, $lng]) {
            $no = $i + 1;
            $user = $this->akunUji("relawan{$no}@floodsense.test", $nama, 'relawan', sprintf('+62812900002%02d', $no));

            ProfilRelawan::updateOrCreate(['id_user' => $user->id], [
                'keahlian' => $keahlian,
                'perlengkapan' => str_contains($keahlian, 'evakuasi') ? 'perahu karet, kotak P3K' : 'kotak P3K',
                'kecamatan' => $kecamatan,
                'status_ketersediaan' => $status,
                'latitude_terkini' => $lat,
                'longitude_terkini' => $lng,
            ]);
        }
    }
}
