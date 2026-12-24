<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('riwayat_status', function (Blueprint $table) {
            $table->increments('id_riwayat');
            $table->unsignedInteger('id_bantuan');
            $table->unsignedBigInteger('id_user')->nullable();
            $table->string('status', 20);
            $table->text('catatan')->nullable();
            $table->timestamp('dibuat_pada')->useCurrent();

            $table->foreign('id_bantuan')->references('id_bantuan')->on('permintaan_bantuan')->cascadeOnDelete();
            $table->foreign('id_user')->references('id')->on('users')->nullOnDelete();
            $table->index(['id_bantuan', 'dibuat_pada']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('riwayat_status');
    }
};
