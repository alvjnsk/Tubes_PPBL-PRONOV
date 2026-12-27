<?php

namespace Tests\Unit;

use App\Modules\Assistance\SawService;
use InvalidArgumentException;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class SawServiceTest extends TestCase
{
    // Vektor 1: contoh FS-2611-0042 di PRD.
    public function test_vektor_1_darurat(): void
    {
        $hasil = (new SawService)->hitung(5, ['lansia', 'anak'], ['evakuasi'], 85, 3);

        $this->assertSame(77.0, $hasil['skor']);
        $this->assertSame('Darurat', $hasil['tingkat']);
        $this->assertSame(['C1' => 9, 'C2' => 25, 'C3' => 20, 'C4' => 20, 'C5' => 3], $hasil['rincian']);
    }

    // Vektor 2: contoh proposal di PRD.
    public function test_vektor_2_tinggi(): void
    {
        $hasil = (new SawService)->hitung(3, ['lansia'], ['obat'], 40, 20);

        $this->assertSame(54.0, $hasil['skor']);
        $this->assertSame('Tinggi', $hasil['tingkat']);
        $this->assertSame(['C1' => 6, 'C2' => 15, 'C3' => 15, 'C4' => 12, 'C5' => 6], $hasil['rincian']);
    }

    public function test_vektor_3_sedang(): void
    {
        $hasil = (new SawService)->hitung(1, [], ['air_bersih'], 10, 0);

        $this->assertLessThan(45, $hasil['skor']);
        $this->assertSame('Sedang', $hasil['tingkat']);
    }

    public static function batasRentang(): array
    {
        // [kriteria, argumen yang diganti, poin yang diharapkan]
        return [
            '2 orang' => ['C1', ['jumlahOrang' => 2], 6],
            '4 orang' => ['C1', ['jumlahOrang' => 4], 9],
            '7 orang' => ['C1', ['jumlahOrang' => 7], 12],
            '10 orang' => ['C1', ['jumlahOrang' => 10], 12],
            '11 orang' => ['C1', ['jumlahOrang' => 11], 15],
            'air 9,99 cm' => ['C4', ['ketinggianAir' => 9.99], 4],
            'air 10 cm' => ['C4', ['ketinggianAir' => 10], 8],
            'air 30 cm' => ['C4', ['ketinggianAir' => 30], 8],
            'air 30,5 cm' => ['C4', ['ketinggianAir' => 30.5], 12],
            'air 50 cm' => ['C4', ['ketinggianAir' => 50], 12],
            'air 80 cm' => ['C4', ['ketinggianAir' => 80], 16],
            'air 80,01 cm' => ['C4', ['ketinggianAir' => 80.01], 20],
            'tunggu 14 menit' => ['C5', ['menitTunggu' => 14], 3],
            'tunggu 15 menit' => ['C5', ['menitTunggu' => 15], 6],
            'tunggu 31 menit' => ['C5', ['menitTunggu' => 31], 9],
            'tunggu 61 menit' => ['C5', ['menitTunggu' => 61], 12],
            'tunggu 120 menit' => ['C5', ['menitTunggu' => 120], 12],
            'tunggu 121 menit' => ['C5', ['menitTunggu' => 121], 15],
        ];
    }

    #[DataProvider('batasRentang')]
    public function test_batas_rentang(string $kriteria, array $ganti, int $poin): void
    {
        $argumen = array_merge([
            'jumlahOrang' => 1, 'kondisiRentan' => null, 'kategori' => 'makanan',
            'ketinggianAir' => null, 'menitTunggu' => 0,
        ], $ganti);

        $this->assertSame($poin, (new SawService)->hitung(...$argumen)['rincian'][$kriteria]);
    }

    public function test_tanpa_data_sensor_c4_nol(): void
    {
        $hasil = (new SawService)->hitung(1, null, 'makanan', null, 0);

        $this->assertSame(0, $hasil['rincian']['C4']);
        $this->assertSame(16.0, $hasil['skor']);
    }

    public function test_penyelamatan_selalu_darurat_dengan_skor_asli(): void
    {
        $hasil = (new SawService)->hitung(1, null, 'makanan,penyelamatan', null, 0);

        $this->assertSame(36.0, $hasil['skor']);
        $this->assertSame('Darurat', $hasil['tingkat']);
    }

    public function test_batas_level(): void
    {
        $saw = new SawService;

        // 6 + 25 + 20 + 16 + 3 = 70
        $this->assertSame('Darurat', $saw->hitung(2, 'lansia,anak', 'evakuasi', 60, 0)['tingkat']);
        // 3 + 15 + 15 + 12 + 3 = 48 dan 3 + 15 + 10 + 12 + 3 = 43
        $this->assertSame('Tinggi', $saw->hitung(1, 'lansia', 'obat', 40, 0)['tingkat']);
        $this->assertSame('Sedang', $saw->hitung(1, 'lansia', 'air_bersih', 40, 0)['tingkat']);
    }

    public function test_kategori_tidak_dikenal_ditolak(): void
    {
        $this->expectException(InvalidArgumentException::class);

        (new SawService)->hitung(1, null, 'logistik', null, 0);
    }
}
