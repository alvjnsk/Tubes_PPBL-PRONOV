<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::table('ew_reports', function (Blueprint $table) {
            $table->decimal('water_cm', 8, 2)->nullable();
            $table->string('road_access', 100)->nullable();
        });
    }
    public function down(): void {
        Schema::table('ew_reports', function (Blueprint $table) {
            $table->dropColumn(['water_cm','road_access']);
        });
    }
};
