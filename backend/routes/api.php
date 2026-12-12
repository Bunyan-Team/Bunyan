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
            'success' => $dbConnected,
            'message' => $dbConnected ? 'Bunyan API is running.' : 'Database connection failed.',
            'data' => [
                'app' => 'Bunyan API',
                'database' => config('database.default'),
                'db_connected' => $dbConnected,
            ],
            'meta' => null,
        ], $dbConnected ? 200 : 503);
    });

    // Public Lookups (Phase 1)
    Route::get('/lookups/locations', [LookupController::class, 'locations']);
    Route::get('/lookups/categories', [LookupController::class, 'categories']);

    Route::prefix('auth')->group(function () {
        Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:6,1,bunyan-register');
        Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1,bunyan-login');

        Route::middleware('auth:sanctum')->group(function () {
            Route::get('/me', [AuthController::class, 'me']);
            Route::post('/logout', [AuthController::class, 'logout']);
        });
    });
});
