<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('penugasan_relawan', function (Blueprint $table) {
            $table->increments('id_penugasan');
            $table->unsignedInteger('id_bantuan');
            $table->unsignedBigInteger('id_user');
            $table->decimal('jarak_km', 6, 2);
            $table->decimal('skor_kecocokan', 5, 2);
            $table->string('status_penugasan', 20)->default('Menunggu Respons');
            $table->timestamp('waktu_ditugaskan')->useCurrent();
            $table->timestamp('waktu_respon')->nullable();
            $table->timestamp('waktu_selesai')->nullable();

            $table->foreign('id_bantuan')->references('id_bantuan')->on('permintaan_bantuan')->cascadeOnDelete();
            $table->foreign('id_user')->references('id')->on('users')->restrictOnDelete();
            $table->index(['id_user', 'status_penugasan']);
            $table->index('id_bantuan');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('penugasan_relawan');
    }
};
