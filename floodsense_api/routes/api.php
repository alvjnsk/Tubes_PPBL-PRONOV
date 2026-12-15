<?php
use App\Modules\Assistance\PermintaanController;
use App\Modules\Core\AuthController;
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
});

// Modul Permintaan Bantuan & Relawan
Route::middleware(['auth:sanctum','role:warga'])->group(function(){
 Route::post('/permintaan',[PermintaanController::class,'store']);
});
