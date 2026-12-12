<?php

namespace App\Providers;

use App\Models\Owner;
use App\Models\ServiceProvider;
use App\Models\User;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\ServiceProvider as BaseServiceProvider;

class AppServiceProvider extends BaseServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        Relation::enforceMorphMap([
            'user' => User::class,
            'owner' => Owner::class,
            'provider' => ServiceProvider::class,
        ]);
    }
}
