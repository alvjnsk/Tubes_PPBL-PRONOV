<?php

namespace App\Modules\Assistance;

/** Jarak antara dua koordinat di permukaan bumi (rumus Haversine), dalam kilometer. */
final class Haversine
{
    private const RADIUS_BUMI_KM = 6371;

    public static function km(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $a = sin(deg2rad($lat2 - $lat1) / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin(deg2rad($lng2 - $lng1) / 2) ** 2;

        return 2 * self::RADIUS_BUMI_KM * asin(min(1, sqrt($a)));
    }
}
