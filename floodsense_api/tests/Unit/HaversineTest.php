<?php

namespace Tests\Unit;

use App\Modules\Assistance\Haversine;
use PHPUnit\Framework\TestCase;

class HaversineTest extends TestCase
{
    public function test_titik_yang_sama_berjarak_nol(): void
    {
        $this->assertSame(0.0, Haversine::km(-6.9567, 107.6935, -6.9567, 107.6935));
    }

    // Gedung Sate ke Alun-Alun Bandung: 2,508 km (dicek dengan rumus law of cosines).
    public function test_dua_titik_di_bandung(): void
    {
        $this->assertEqualsWithDelta(2.508, Haversine::km(-6.9025, 107.6187, -6.92183, 107.60699), 0.005);
    }

    // 0,018 derajat lintang = 0,018 * 111,195 km.
    public function test_selisih_lintang_dan_simetris(): void
    {
        $this->assertEqualsWithDelta(2.0015, Haversine::km(-6.9567, 107.6935, -6.9387, 107.6935), 0.001);
        $this->assertSame(
            Haversine::km(-6.9567, 107.6935, -6.9387, 107.6935),
            Haversine::km(-6.9387, 107.6935, -6.9567, 107.6935),
        );
    }
}
