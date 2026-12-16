<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('penanganans', function (Blueprint $table) {
            $table->id();
            $table->string('status_label')->default('AKTIF'); // KRITIS atau AKTIF
            $table->string('location');
            $table->string('title');
            $table->integer('progress_percent')->default(15);
            $table->string('team_code', 10);
            $table->string('team_name');
            $table->string('team_status_note');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('penanganans');
    }
};