<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void {
  Schema::create('ew_points', function(Blueprint $t){$t->id();$t->string('region');$t->string('name');$t->decimal('lat',10,7);$t->decimal('lng',10,7);$t->text('description')->nullable();$t->text('guidance')->nullable();$t->timestamps();});
  Schema::create('ew_readings', function(Blueprint $t){$t->id();$t->foreignId('point_id')->constrained('ew_points');$t->decimal('water_cm',8,2);$t->decimal('rain_mm',8,2);$t->string('source');$t->boolean('simulation');$t->timestamp('observed_at');$t->string('risk')->nullable();$t->string('model')->nullable();$t->string('quality');$t->text('reason')->nullable();$t->timestamps();$t->index(['point_id','observed_at']);});
  Schema::create('ew_alerts', function(Blueprint $t){$t->id();$t->foreignId('point_id')->constrained('ew_points');$t->foreignId('reading_id')->unique()->constrained('ew_readings');$t->string('risk');$t->boolean('simulation');$t->string('region');$t->text('message');$t->string('status')->default('published');$t->timestamps();});
  Schema::create('ew_alert_reads', function(Blueprint $t){$t->id();$t->foreignId('alert_id')->constrained('ew_alerts');$t->foreignId('user_id')->constrained('users')->cascadeOnDelete();$t->timestamp('read_at');$t->unique(['alert_id','user_id']);});
  Schema::create('ew_reports', function(Blueprint $t){$t->id();$t->foreignId('user_id')->constrained('users');$t->string('region');$t->string('location');$t->decimal('lat',10,7)->nullable();$t->decimal('lng',10,7)->nullable();$t->timestamp('observed_at');$t->text('description');$t->string('photo_path')->nullable();$t->string('photo_mime')->nullable();$t->string('status')->default('Menunggu');$t->text('review_note')->nullable();$t->foreignId('reviewed_by')->nullable()->constrained('users');$t->timestamp('reviewed_at')->nullable();$t->timestamps();});
  Schema::create('ew_audit', function(Blueprint $t){$t->id();$t->unsignedBigInteger('user_id')->nullable();$t->string('event');$t->unsignedBigInteger('entity_id')->nullable();$t->text('details')->nullable();$t->timestamp('created_at');});
 }
 public function down(): void {foreach(['ew_audit','ew_reports','ew_alert_reads','ew_alerts','ew_readings','ew_points'] as $table) Schema::dropIfExists($table);}
};
