<?php
namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\EarlyWarningPoint;

class EarlyWarningDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->environment('production')) {
            throw new \RuntimeException('Data demo tidak boleh digunakan di produksi.');
        }
        // Example coordinates, not actual IoT installations. No readings are
        // fabricated here; input simulation through admin to exercise ML.
        $points = [
            ['Braga', 'DEMO - Braga', -6.9175, 107.6095],
            ['Cikapundung', 'DEMO - Cikapundung', -6.9008, 107.6080],
            ['Wilayah lainnya', 'DEMO - Bandung Timur', -6.9190, 107.6650],
        ];
        foreach ($points as [$region, $name, $lat, $lng]) {
            EarlyWarningPoint::firstOrCreate(['name' => $name, 'region' => $region], [
                'region' => $region, 'name' => $name, 'lat' => $lat, 'lng' => $lng,
                'description' => 'Titik demonstrasi akademik; bukan lokasi sensor aktif.',
                'guidance' => 'Ikuti informasi resmi pihak berwenang.',
            ]);
        }
    }
}
