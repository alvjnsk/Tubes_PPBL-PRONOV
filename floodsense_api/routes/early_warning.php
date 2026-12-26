<?php
use App\Modules\EarlyWarning\EarlyWarningController as EW;
use App\Modules\EarlyWarning\EarlyWarningAccess;
use Illuminate\Support\Facades\Route;
Route::prefix('early-warning')->middleware(['auth:sanctum',EarlyWarningAccess::class,'throttle:120,1'])->group(function(){
 Route::get('/points',[EW::class,'points']);
 Route::get('/alerts',[EW::class,'alerts']);
 Route::post('/alerts/{id}/read',[EW::class,'readAlert'])->whereNumber('id');
 Route::get('/reports',[EW::class,'reports']);
 Route::post('/reports',[EW::class,'createReport']);
 Route::get('/reports/{id}',[EW::class,'report'])->whereNumber('id');
 Route::post('/reports/{id}/review',[EW::class,'review'])->whereNumber('id');
 Route::post('/points',[EW::class,'createPoint']);
 Route::post('/points/{id}/info',[EW::class,'updateInfo'])->whereNumber('id');
 Route::post('/readings',[EW::class,'ingest']);
});
