<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void {
        Schema::table('penanganans', function (Blueprint $table) {
            $table->foreignId('ew_report_id')->nullable()->constrained('ew_reports')->restrictOnDelete();
        });
    }
    public function down(): void {
        Schema::table('penanganans', function (Blueprint $table) {
            $table->dropConstrainedForeignId('ew_report_id');
        });
    }
};
