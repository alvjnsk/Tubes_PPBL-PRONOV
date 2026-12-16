<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('flood_monitorings', function (Blueprint $table) {
            $table->id();
            $table->string('location_name')->unique();
            $table->string('alert_title');
            $table->string('alert_prefix');
            $table->string('alert_highlight');
            $table->text('alert_suffix');
            $table->string('last_updated');
            $table->string('reservoir_name');
            $table->integer('water_level_cm');
            $table->string('water_level_status');
            $table->integer('rainfall_mm');
            $table->string('rainfall_status');
            $table->string('cctv_location');
            $table->string('cctv_street_level');
            $table->string('cctv_image_url');
            $table->boolean('has_unread_notification')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('flood_monitorings');
    }
};