<?php

namespace App\Http\Middleware;

use App\Services\ActivityLog;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

/**
 * DPDP activity log for the web and mobile APIs (appended to the `api` group).
 * After a successful response for a signed-in user it records:
 *  - every change: POST / PUT / PATCH / DELETE (field names only, no values);
 *  - every opening of a record that holds personal data (VIEW_ROUTES).
 * Sign-in / token / notification housekeeping is skipped (login_histories
 * already records sign-ins).
 */
class LogActivity
{
    /** GET routes that show one person's personal data. */
    private const VIEW_ROUTES = [
        'api/v1/artists/{id}', 'api/v1/engagement-partners/{id}', 'api/v1/users/{id}', 'api/v1/profile-updates/{id}',
        'api/v1/data-requests/{id}', 'api/v1/bookings/{id}', 'api/v1/partner/artists/{id}',
        'api/mobile/v1/console/artists/{id}', 'api/mobile/v1/console/partners/{id}', 'api/mobile/v1/console/users/{id}',
        'api/mobile/v1/console/profile-updates/{id}', 'api/mobile/v1/console/data-requests/{id}', 'api/mobile/v1/console/bookings/{id}',
        'api/mobile/v1/partner/artists/{id}',
    ];

    /** Writes not worth an audit entry. */
    private const SKIP = ['api/v1/auth/*', 'api/mobile/v1/auth/*', 'api/v1/account-status/*', 'api/mobile/v1/console/account-status/*', 'api/v1/notifications*', 'api/mobile/v1/notifications*', 'api/v1/kyc/*'];

    /** Input keys never recorded, not even by name. */
    private const SECRET = ['password', 'password_confirmation', 'current_password', 'captcha', 'captcha_key', '_token', '_method'];

    /** First path segments that need the second one to name the area. */
    private const GROUPS = ['masters', 'partner', 'artist', 'console', 'cms', 'public'];

    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        try {
            $this->log($request, $response);
        } catch (\Throwable) {
            // never break a request because of the audit trail
        }

        return $response;
    }

    private function log(Request $request, Response $response): void
    {
        $uri = $request->route()?->uri();
        $user = auth('api')->user();
        if (! $uri || ! $user || $response->getStatusCode() >= 400 || Str::is(self::SKIP, $uri)) {
            return;
        }

        $method = $request->method();
        $isView = $method === 'GET';
        if ($isView && ! in_array($uri, self::VIEW_ROUTES, true)) {
            return;
        }

        // Same area names for web and mobile: mobile console/x -> x, partners -> engagement-partners.
        $path = preg_replace(['#^api/(mobile/)?v1/#', '#^console/#', '#^partners(/|$)#'], ['', '', 'engagement-partners$1'], $uri);
        $segments = array_values(array_filter(explode('/', $path), fn ($s) => ! str_starts_with($s, '{')));
        $area = $segments[0] ?? 'api';
        if (in_array($area, self::GROUPS, true) && isset($segments[1])) {
            $area .= '/'.$segments[1];
        }
        $action = count($segments) > substr_count($area, '/') + 1 ? end($segments) : null;

        $params = $request->route()->parameters();
        $subjectId = null;
        foreach (['id', 'artistId', 'userId'] as $key) {
            if (isset($params[$key]) && ctype_digit((string) $params[$key])) {
                $subjectId = (int) $params[$key];
                break;
            }
        }

        $event = match (true) {
            $isView => 'viewed',
            $method === 'DELETE' => 'deleted',
            $method === 'POST' && $subjectId === null && $action === null => 'created',
            default => 'updated',
        };
        $verb = ['viewed' => 'Viewed', 'deleted' => 'Deleted', 'created' => 'Created', 'updated' => 'Updated'][$event];
        $description = trim($verb.' '.str_replace(['-', '/'], [' ', ' › '], $area).($subjectId ? ' #'.$subjectId : '').($action ? ' ('.str_replace('-', ' ', $action).')' : ''));

        $fields = $isView ? [] : array_values(array_diff(array_keys($request->except(self::SECRET)), self::SECRET));
        $fields = array_values(array_filter($fields, fn ($k) => ! preg_match('/token|otp|secret/i', (string) $k)));

        ActivityLog::record($event, $description, $area, $subjectId, array_filter([
            'fields' => array_slice($fields, 0, 60),
            'status' => $response->getStatusCode(),
            'client' => str_starts_with($uri, 'api/mobile/') ? 'mobile' : 'web',
        ]), $request, (int) $user->id, (int) $user->role_id);
    }
}
