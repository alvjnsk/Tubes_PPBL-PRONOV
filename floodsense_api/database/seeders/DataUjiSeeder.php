<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use RuntimeException;

class DataUjiSeeder extends Seeder
{
    use BuatAkunUji;

    // php artisan db:seed --class=DataUjiSeeder
    public function run(): void
    {
        if (app()->environment('production')) {
            throw new RuntimeException('Data uji tidak boleh dijalankan di server rilis.');
        }

        $this->call([
            SensorSimulasiSeeder::class,
            RelawanUjiSeeder::class,
            WargaUjiSeeder::class,
            PermintaanUjiSeeder::class,
        ]);

        $this->akunUji('admin@floodsense.test', 'Admin Uji', 'admin', '+6281290000001');
    }
}
