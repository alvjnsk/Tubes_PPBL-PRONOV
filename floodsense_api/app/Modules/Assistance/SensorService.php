<?php

namespace App\Modules\Assistance;

class SensorService
{
    /**
     * Sensor aktif terdekat dalam radius yang pembacaan terakhirnya masih baru.
     *
     * @return array{sensor: Sensor, ketinggian_air: float}|null
     */
    public function terdekat(float $lat, float $lng): ?array
    {
        $radius = config('floodsense.radius_sensor_km');
        $batas = now()->subMinutes(config('floodsense.sensor_max_umur_menit'));

        $kandidat = Sensor::where('status_perangkat', Sensor::AKTIF)->get()
            ->map(fn (Sensor $s) => [$s, $this->jarakKm($lat, $lng, $s->latitude, $s->longitude)])
            ->filter(fn (array $k) => $k[1] <= $radius)
            ->sortBy(fn (array $k) => $k[1]);

        foreach ($kandidat as [$sensor]) {
            $bacaan = $sensor->riwayat()
                ->where('waktu_catat', '<=', now()->addMinutes(10))
                ->latest('waktu_catat')
                ->latest('id_riwayat_sensor')
                ->first();

            if ($bacaan && $bacaan->waktu_catat->gte($batas)) {
                return ['sensor' => $sensor, 'ketinggian_air' => $bacaan->ketinggian_air];
            }
        }

        return null;
    }

    // Rumus Haversine.
    public function jarakKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $a = sin(deg2rad($lat2 - $lat1) / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin(deg2rad($lng2 - $lng1) / 2) ** 2;

        return 2 * 6371 * asin(min(1, sqrt($a)));
    }
}
