<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('laporan_wargas', function (Blueprint $table) {
            $table->id();
            $table->string('initials', 5);
            $table->string('reporter_name');
            $table->string('time_ago');
            $table->string('location');
            $table->string('district');
            $table->integer('water_level_cm');
            $table->string('severity')->default('normal'); // critical, warning, normal
            $table->string('road_access');
            $table->boolean('is_road_blocked')->default(false);
            $table->string('image_url')->nullable();
            $table->boolean('is_verified')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('laporan_wargas');
    }
};