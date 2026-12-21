<?php

use App\Http\Controllers\DpdpTestController;
use App\Http\Controllers\MaintenanceController;
use Illuminate\Support\Facades\Route;

/*
 * This Laravel app is API only (routes/api.php, /api/v1/*). The website and
 * the Admin / Artist / Engagement Partner consoles are the Next.js app in
 * /frontend. The only web route left is the cache-clear helper.
 */
Route::get('/clearit', [MaintenanceController::class, 'clearit'])->name('clearit');

Route::get('/checkfun', [MaintenanceController::class, 'checkfun'])->name('checkfun');

// DPDP encryption helpers test page: local only (404 unless APP_ENV=local).
Route::get('/dpdp-test', DpdpTestController::class)->name('dpdp-test');
