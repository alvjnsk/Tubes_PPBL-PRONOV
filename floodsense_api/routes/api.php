<?php
use App\Modules\Core\AuthController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\PantauController;
use App\Http\Controllers\Api\PenangananController;
use App\Http\Controllers\Api\VerifikasiController;

Route::get('/health', fn () => ['status' => 'ok', 'app' => 'FloodSense', 'version' => '0.2-auth']);
Route::get('/regions', fn () => ['regions' => config('floodsense.regions')]);

Route::prefix('auth')->middleware('throttle:10,1')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/home/{role}', [AuthController::class, 'home'])->whereIn('role', ['warga', 'admin', 'relawan']);

    // Pantau
    Route::get('/pantau', [PantauController::class, 'index']);
    Route::post('/pantau/peringatan-dini', [PantauController::class, 'kirimPeringatan']);

    // Verifikasi & Laporan Warga
    Route::get('/verifikasi', [VerifikasiController::class, 'index']);
    Route::post('/verifikasi', [VerifikasiController::class, 'store']);
    Route::post('/verifikasi/{id}/verify', [VerifikasiController::class, 'verify']);
    Route::delete('/verifikasi/{id}', [VerifikasiController::class, 'destroy']);

    // Penanganan
    Route::get('/penanganan', [PenangananController::class, 'index']);
    Route::post('/penanganan', [PenangananController::class, 'store']);
});