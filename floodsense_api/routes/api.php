<?php
use App\Modules\Assistance\KetersediaanController;
use App\Modules\Assistance\PenugasanController;
use App\Modules\Assistance\PermintaanController;
use App\Modules\Assistance\ProfilRelawanController;
use App\Modules\Core\AuthController;
use App\Http\Controllers\Api\PantauController;
use App\Http\Controllers\Api\PenangananController;
use App\Http\Controllers\Api\VerifikasiController;
use Illuminate\Support\Facades\Route;
Route::get('/health',fn()=>['status'=>'ok','app'=>'FloodSense','version'=>'0.2-auth']);
Route::get('/regions',fn()=>['regions'=>config('floodsense.regions')]);
Route::prefix('auth')->middleware('throttle:10,1')->group(function(){
 Route::post('/register',[AuthController::class,'register']);
 Route::post('/login',[AuthController::class,'login']);
});
Route::middleware('auth:sanctum')->group(function(){
 Route::get('/auth/me',[AuthController::class,'me']);
 Route::post('/auth/logout',[AuthController::class,'logout']);
 Route::get('/home/{role}',[AuthController::class,'home'])->whereIn('role',['warga','admin','relawan']);
 Route::middleware(['auth:sanctum','role:admin'])->group(function(){
 Route::get('/permintaan/antrean',[PermintaanController::class,'antrean']);
 Route::post('/permintaan/{id}/verifikasi',[PermintaanController::class,'verifikasi'])->whereNumber('id');
 Route::post('/permintaan/{id}/tolak',[PermintaanController::class,'tolak'])->whereNumber('id');
});
});

// Modul Permintaan Bantuan & Relawan
Route::middleware(['auth:sanctum','role:warga'])->group(function(){
 Route::post('/permintaan',[PermintaanController::class,'store']);
 Route::get('/permintaan/saya',[PermintaanController::class,'saya']);
});

// Penugasan relawan
Route::middleware(['auth:sanctum','role:relawan'])->group(function(){
 Route::get('/relawan/ketersediaan',[KetersediaanController::class,'show']);
 Route::put('/relawan/ketersediaan',[KetersediaanController::class,'update']);
 Route::get('/relawan/profil',[ProfilRelawanController::class,'show']);
 Route::put('/relawan/profil',[ProfilRelawanController::class,'update']);
 Route::get('/penugasan',[PenugasanController::class,'index']);
 Route::post('/penugasan/{id}/terima',[PenugasanController::class,'terima'])->whereNumber('id');
 Route::post('/penugasan/{id}/tolak',[PenugasanController::class,'tolak'])->whereNumber('id');
 Route::post('/penugasan/{id}/berangkat',[PenugasanController::class,'berangkat'])->whereNumber('id');
 Route::post('/penugasan/{id}/selesai',[PenugasanController::class,'selesai'])->whereNumber('id');
});


// Modul pemantauan, laporan warga, dan penanganan Alvin.
Route::middleware(['auth:sanctum', 'role:admin,warga'])->group(function () {
    Route::get('/pantau', [PantauController::class, 'index']);
    Route::get('/verifikasi', [VerifikasiController::class, 'index']);
});
Route::middleware(['auth:sanctum', 'role:warga'])->group(function () {
    Route::post('/verifikasi', [VerifikasiController::class, 'store']);
});
Route::middleware(['auth:sanctum', 'role:admin'])->group(function () {
    Route::post('/pantau/peringatan-dini', [PantauController::class, 'kirimPeringatan']);
    Route::post('/verifikasi/{id}/verify', [VerifikasiController::class, 'verify'])->whereNumber('id');
    Route::delete('/verifikasi/{id}', [VerifikasiController::class, 'destroy'])->whereNumber('id');
    Route::get('/penanganan', [PenangananController::class, 'index']);
    Route::post('/penanganan', [PenangananController::class, 'store']);
});
