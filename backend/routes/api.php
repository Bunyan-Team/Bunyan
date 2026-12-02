<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\LookupController;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', function () {
        $dbConnected = false;
        try {
            DB::connection()->getPdo();
            $dbConnected = true;
        } catch (\Throwable) {
            $dbConnected = false;
        }

        return response()->json([
            'status' => $dbConnected ? 'ok' : 'degraded',
            'app' => 'Bunyan API',
            'database' => config('database.default'),
            'db_connected' => $dbConnected,
        ]);
    });

    // Public Lookups (Sprint 1)
    Route::get('/lookups/locations', [LookupController::class, 'locations']);
    Route::get('/lookups/categories', [LookupController::class, 'categories']);

    // Authentication (Sprint 1)
    Route::prefix('auth')->group(function () {
        Route::post('/register', [AuthController::class, 'register']);
        Route::post('/login', [AuthController::class, 'login']);

        Route::middleware('auth:sanctum')->group(function () {
            Route::get('/me', [AuthController::class, 'me']);
            Route::post('/logout', [AuthController::class, 'logout']);
        });
    });
});
