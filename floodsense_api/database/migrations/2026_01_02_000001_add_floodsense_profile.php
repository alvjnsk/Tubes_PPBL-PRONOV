<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void { Schema::table('users', function(Blueprint $t){
  $t->string('role',20)->default('warga')->index();
  $t->string('phone',20)->nullable()->unique();
  $t->string('region',100)->nullable();
  $t->timestamp('consented_at')->nullable();
 }); }
 public function down(): void { Schema::table('users',function(Blueprint $t){$t->dropUnique(['phone']);$t->dropIndex(['role']);$t->dropColumn(['role','phone','region','consented_at']);}); }
};
