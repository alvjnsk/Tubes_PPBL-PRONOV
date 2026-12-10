<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Tabel milik modul sensor, dibuat di sini karena belum ada.
        Schema::create('sensor', function (Blueprint $table) {
            $table->increments('id_sensor');
            $table->string('nama_lokasi', 100);
            $table->decimal('latitude', 10, 8);
            $table->decimal('longitude', 11, 8);
            $table->string('status_perangkat', 20)->default('Aktif');
            $table->decimal('batas_ambang', 6, 2)->nullable();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sensor');
    }
};
