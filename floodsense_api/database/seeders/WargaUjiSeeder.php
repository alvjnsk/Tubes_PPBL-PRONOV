<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use RuntimeException;

class WargaUjiSeeder extends Seeder
{
    use BuatAkunUji;

    public function run(): void
    {
        if (app()->environment('production')) {
            throw new RuntimeException('Data uji tidak boleh dijalankan di server rilis.');
        }

        foreach (['Nayla Putri', 'Rizky Hidayat', 'Siti Aminah', 'Teguh Santoso', 'Wulan Sari'] as $i => $nama) {
            $no = $i + 1;
            $this->akunUji("warga{$no}@floodsense.test", $nama, 'warga', sprintf('+62812900001%02d', $no));
        }
    }
}
