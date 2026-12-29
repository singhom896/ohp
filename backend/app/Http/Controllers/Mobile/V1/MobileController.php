<?php

namespace App\Http\Controllers\Mobile\V1;

use App\Http\Controllers\Controller;
use App\Models\Module;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

/**
 * Base class for the mobile API (/api/mobile/v1).
 *
 * Response envelope (same shape the app parses everywhere):
 *   success: { success: true,  message, data }
 *   error:   { success: false, message, code, errors? }
 */
abstract class MobileController extends Controller
{
    public const ARTIST_ROLES = [5, 6, 7];
    public const PARTNER_ROLE = 11;
    public const ZCC_ROLE = 8;
    public const STAFF_ROLES = [1, 2, 3, 4];
    public const TYPE_LABELS = [5 => 'Individual Artist', 6 => 'Artist Group', 7 => 'Organisation / Institute'];

    /** Mobile app area for a role. */
    public static function appFor(int $roleId): string
    {
        return match (true) {
            in_array($roleId, self::ARTIST_ROLES, true) => 'artist',
            $roleId === self::PARTNER_ROLE => 'partner',
            in_array($roleId, \App\Support\ZccScope::ROLES, true) => 'zcc', // ZCC and Cultural Centre
            in_array($roleId, self::STAFF_ROLES, true) => 'admin',
            default => 'unsupported',
        };
    }

    protected function ok(mixed $data = null, string $message = 'OK', int $status = 200): JsonResponse
    {
        return response()->json(['success' => true, 'message' => $message, 'data' => $data], $status);
    }

    protected function fail(string $message, int $status = 400, ?string $code = null, mixed $errors = null): JsonResponse
    {
        $body = ['success' => false, 'message' => $message, 'code' => $code];
        if ($errors !== null) {
            $body['errors'] = $errors;
        }

        return response()->json($body, $status);
    }

    protected function meta(LengthAwarePaginator $page): array
    {
        return [
            'current_page' => $page->currentPage(),
            'last_page' => $page->lastPage(),
            'per_page' => $page->perPage(),
            'total' => $page->total(),
        ];
    }

    protected function perPage(Request $request, int $default = 20): int
    {
        return max(5, min(50, $request->integer('per_page', $default)));
    }

    protected function user(Request $request): User
    {
        return $request->user();
    }

    protected function requireRoles(Request $request, array $roles, string $message): User
    {
        $user = $request->user();
        abort_unless($user && in_array((int) $user->role_id, $roles, true), 403, $message);

        return $user;
    }

    protected function artistUser(Request $request): User
    {
        return $this->requireRoles($request, self::ARTIST_ROLES, 'This section is available to artist accounts only.');
    }

    protected function partnerUser(Request $request): User
    {
        return $this->requireRoles($request, [self::PARTNER_ROLE], 'This section is available to Engagement Partner accounts only.');
    }

    /**
     * An account that may post opportunities (My Opportunities, and the artist search used to
     * invite artists): Engagement Partner, Zonal Cultural Centre or Cultural Centre.
     * Partner profile, shortlist, engagements, bookings and reports stay partnerUser().
     */
    protected function posterUser(Request $request): User
    {
        return $this->requireRoles($request, [self::PARTNER_ROLE, ...\App\Support\ZccScope::ROLES],
            'This section is available to Engagement Partner, Zonal Cultural Centre and Cultural Centre accounts only.');
    }

    protected function can(string $pageUrl, string $action): bool
    {
        $module = Module::query()->where('page_url', $pageUrl)->where('active', 1)->first();

        return $module && Gate::allows('has-permission', [$module->module_id, $action]);
    }

    /** Absolute URL for a path under backend/public. */
    protected function fileUrl(?string $path): ?string
    {
        if (! $path) {
            return null;
        }
        if (preg_match('#^https?://#i', $path)) {
            return $path;
        }
        $url = asset(ltrim($path, '/'));
        if (str_starts_with($url, '/')) {
            $parts = parse_url((string) config('app.url'));
            $url = ($parts['scheme'] ?? 'http').'://'.($parts['host'] ?? 'localhost')
                .(isset($parts['port']) ? ':'.$parts['port'] : '').$url;
        }

        return $url;
    }

    /** URL for a path on the public_uploads disk. */
    protected function uploadUrl(?string $path): ?string
    {
        // DPDP: KYC documents are private: a signed link for a verifier / the owner, else null.
        if (\App\Support\KycStorage::isKyc($path)) {
            return \App\Support\KycStorage::url($path);
        }

        return $path ? $this->fileUrl('uploads/'.ltrim($path, '/')) : null;
    }

    protected function iso(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return null;
        }

        return \Illuminate\Support\Carbon::parse($value)->toIso8601String();
    }

    // ------------------------------------------------------- social media

    /** The four fixed social fields of older app builds (kept in responses and accepted as input). */
    public const LEGACY_SOCIAL = ['facebook', 'instagram', 'twitter', 'youtube'];

    /**
     * social_links: [{platform, value}, ...] (array or JSON string, as the web).
     * Older app builds send facebook / instagram / twitter / youtube instead;
     * those become social_links rows when social_links itself is not sent.
     */
    protected function prepareSocialLinks(Request $request, string $field = 'social_links'): void
    {
        if (! $request->has($field) && collect(self::LEGACY_SOCIAL)->contains(fn ($k) => $request->has($k))) {
            $request->merge([$field => collect(self::LEGACY_SOCIAL)
                ->map(fn ($k) => ['platform' => $k, 'value' => trim((string) $request->input($k))])
                ->filter(fn ($r) => $r['value'] !== '')->values()->all()]);
        }
        \App\Support\SocialLinks::prepare($request, $field);
    }

    /**
     * Saved links for the app: social_links [{platform, label, value, url}] plus
     * the four older keys (facebook, instagram, twitter, youtube) for older builds.
     */
    protected function socialPayload(mixed $links): array
    {
        $list = collect(\App\Support\SocialLinks::normalize($links))->map(fn ($r) => $r + [
            'label' => \App\Support\SocialLinks::label($r['platform']),
            'url' => \App\Support\SocialLinks::url($r),
        ])->values();
        $legacy = collect(self::LEGACY_SOCIAL)->mapWithKeys(fn ($k) => [$k => $list->firstWhere('platform', $k)['value'] ?? null])->all();

        return ['social_links' => $list->all()] + $legacy;
    }

    /** Platform choices for the "Add social media" picker (web lib/social.ts). */
    protected function socialPlatforms(): array
    {
        return collect(\App\Support\SocialLinks::PLATFORMS)->map(fn ($p, $k) => [
            'value' => $k, 'label' => $p[0], 'handle' => (bool) $p[2],
        ])->values()->all();
    }
}
