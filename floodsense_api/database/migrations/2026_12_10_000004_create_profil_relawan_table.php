<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('profil_relawan', function (Blueprint $table) {
            $table->increments('id_relawan');
            $table->unsignedBigInteger('id_user')->unique();
            $table->string('keahlian', 100)->nullable();
            $table->string('perlengkapan', 150)->nullable();
            $table->string('kecamatan', 50)->nullable();
            $table->string('status_ketersediaan', 20)->default('Tidak Tersedia')->index();
            $table->decimal('latitude_terkini', 10, 8)->nullable();
            $table->decimal('longitude_terkini', 11, 8)->nullable();

            $table->foreign('id_user')->references('id')->on('users')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('profil_relawan');
    }
};
