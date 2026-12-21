<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Routing\Middleware\ThrottleRequests;

/**
 * `throttle:N,M` with a counter of its own for each route.
 *
 * Laravel's ThrottleRequests keys every limit by user (or IP) only, so a route
 * limit such as throttle:6,1 also counted the user's other requests that minute
 * and could refuse the first OTP. Here a route limit counts only that route
 * (method + URI) for that user / IP. The site-wide guard on the route groups
 * (throttle:240,1) keeps one shared counter. An explicit prefix
 * (throttle:10,1,name) is used as given.
 *
 * Registered as the `throttle` alias in bootstrap/app.php.
 */
class PerRouteThrottle extends ThrottleRequests
{
    /** Limits that guard a whole route group and stay shared across routes. */
    private const SHARED = [240];

    public function handle($request, Closure $next, $maxAttempts = 60, $decayMinutes = 1, $prefix = '')
    {
        if ($prefix === '' && is_numeric($maxAttempts) && ! in_array((int) $maxAttempts, self::SHARED, true)) {
            $route = $request->route();
            $prefix = 'route:' . $request->method() . ':' . ($route ? $route->uri() : $request->path()) . ':';
        }

        return parent::handle($request, $next, $maxAttempts, $decayMinutes, $prefix);
    }
}
