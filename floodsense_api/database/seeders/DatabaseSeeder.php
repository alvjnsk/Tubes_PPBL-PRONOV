<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    // Hanya data awal yang ikut ke server rilis. Data uji: DataUjiSeeder.
    public function run(): void
    {
        $this->call([AdminSeeder::class, SensorSimulasiSeeder::class]);
    }
}
