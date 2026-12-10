<?php

namespace Database\Seeders;

use App\Modules\Assistance\Sensor;
use Illuminate\Database\Seeder;

class SensorSimulasiSeeder extends Seeder
{
    // Koordinat perkiraan; dua sensor terakhir dipakai skenario uji.
    public const SENSOR = [
        ['Cikapundung Viaduct (simulasi)', -6.91750000, 107.60980000],
        ['Teras Cikapundung (simulasi)', -6.88450000, 107.60850000],
        ['Braga (simulasi)', -6.91790000, 107.60920000],
        ['SNS-GDB-01 Gedebage (simulasi)', -6.95670000, 107.69350000],
        ['SNS-BJS-01 Bojongsoang (simulasi)', -6.98000000, 107.63500000],
    ];

    public function run(): void
    {
        foreach (self::SENSOR as [$nama, $lat, $lng]) {
            Sensor::updateOrCreate(['nama_lokasi' => $nama], [
                'latitude' => $lat,
                'longitude' => $lng,
                'status_perangkat' => Sensor::AKTIF,
                'api_token' => hash('sha256', Sensor::tokenSimulasi($nama)),
            ]);
        }
    }
}
