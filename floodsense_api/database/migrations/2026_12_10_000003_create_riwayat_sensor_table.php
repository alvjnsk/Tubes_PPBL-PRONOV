<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Tabel milik modul sensor, dibuat di sini karena belum ada.
        Schema::create('riwayat_sensor', function (Blueprint $table) {
            $table->increments('id_riwayat_sensor');
            $table->unsignedInteger('id_sensor');
            $table->decimal('ketinggian_air', 6, 2);
            $table->timestamp('waktu_catat')->useCurrent();

            $table->foreign('id_sensor')->references('id_sensor')->on('sensor')->cascadeOnDelete();
            $table->index(['id_sensor', 'waktu_catat']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('riwayat_sensor');
    }
};
