<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('permintaan_bantuan', function (Blueprint $table) {
            $table->increments('id_bantuan');
            $table->unsignedBigInteger('id_user');
            $table->unsignedInteger('id_sensor')->nullable();
            $table->string('kode_permintaan', 15)->unique();
            $table->integer('jumlah_orang');
            $table->string('kondisi_rentan', 100)->nullable();
            $table->string('kategori_bantuan', 50);
            $table->text('deskripsi')->nullable();
            $table->decimal('latitude', 10, 8);
            $table->decimal('longitude', 11, 8);
            $table->string('kecamatan', 50);
            $table->string('kelurahan', 50)->nullable();
            $table->decimal('ketinggian_air', 6, 2)->nullable();
            $table->decimal('skor_prioritas', 5, 2)->default(0);
            $table->string('tingkat_prioritas', 20);
            $table->string('status_bantuan', 20)->default('Permintaan Diterima');
            $table->timestamp('dibuat_pada')->useCurrent();

            $table->foreign('id_user')->references('id')->on('users')->restrictOnDelete();
            $table->foreign('id_sensor')->references('id_sensor')->on('sensor')->nullOnDelete();
            $table->index(['status_bantuan', 'skor_prioritas']);
            $table->index(['id_user', 'status_bantuan']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('permintaan_bantuan');
    }
};
