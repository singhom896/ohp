<?php

namespace App\Providers;

use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

/**
 * Registers the Flutter mobile app API: routes/mobile.php under /api/mobile/v1.
 *
 * Kept apart from routes/api.php (the Next.js web API) so the two can change
 * independently. Nothing here alters a web route, middleware or setting.
 *
 * Activated by listing this class in bootstrap/providers.php.
 */
class MobileApiServiceProvider extends ServiceProvider
{
    public const PREFIX = 'api/mobile/v1';

    public function boot(): void
    {
        if ($this->app->routesAreCached()) {
            return;
        }

        static::registerRoutes();
    }

    /** Also used by the mobile feature tests, which load the routes themselves. */
    public static function registerRoutes(): void
    {
        Route::middleware('api')
            ->prefix(self::PREFIX)
            ->name('mobile.')
            ->group(base_path('routes/mobile.php'));
    }
}
