<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\NewsletterSubscriber;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Administration on the phone: staff users, roles, newsletter subscribers,
 * login logs and the website content lists (publish / unpublish). Each route
 * checks the module permission of its web module.
 *
 *   GET   console/users ; PATCH console/users/{id}/status
 *   GET   console/roles
 *   GET   console/newsletter
 *   GET   console/logs
 *   GET   console/cms/{resource} ; PATCH console/cms/{resource}/{id}/status
 *
 * Editing content: CmsEditController. Roles, permissions, staff accounts:
 * AccessController. Menus, modules and the artist Excel import stay on the
 * web portal (site structure and bulk files).
 */
class AdminController extends MobileController
{
    /** Roles never listed under Users (Super Admin and artist accounts). */
    private const HIDDEN_ROLES = [1, 5, 6, 7];

    /** resource => [table, page_url, active column, title column, has soft delete] */
    public const CMS = [
        'banners' => ['banners', '/banners', 'active', 'title', false, 'Banners'],
        'content' => ['contents', '/content', 'is_active', 'title', false, 'Content Pages'],
        'documents' => ['documents', '/documents', 'active', 'title', false, 'Documents'],
        'gallery' => ['galleries', '/gallery', 'active', 'title', true, 'Gallery'],
        'videos' => ['videos', '/video', 'active', 'title', true, 'Videos'],
        'testimonials' => ['testimonials', '/testimonial', 'active', 'name', false, 'Testimonials'],
        'ministers' => ['ministers', '/ministers', 'active', 'name', false, 'Ministers'],
    ];

    public function users(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $page = User::query()->with('role')
            ->whereNotIn('role_id', self::HIDDEN_ROLES)
            ->when($request->integer('role_id'), fn ($q, $r) => $q->where('role_id', $r))
            ->when($search !== '', fn ($q) => $q->where(fn ($w) => $w->where('full_name', 'ilike', "%{$search}%")
                ->orWhere('email', 'ilike', "%{$search}%")->orWhere('mobile', 'ilike', "%{$search}%")))
            ->orderByDesc('id')->paginate($this->perPage($request));

        return $this->ok([
            'items' => collect($page->items())->map(fn (User $u) => [
                'id' => $u->id, 'regno' => $u->regno, 'name' => $u->full_name, 'email' => \App\Support\Pii::email($u->email), 'mobile' => \App\Support\Pii::mobile($u->mobile),
                'role' => $u->role?->name, 'role_id' => (int) $u->role_id, 'designation' => $u->designation,
                'active' => (int) $u->active === 1, 'last_login_at' => optional($u->last_login_at)->toIso8601String(),
            ])->values(),
            'meta' => $this->meta($page),
            'roles' => DB::table('roles')->where('active', 1)->whereNotIn('role_id', self::HIDDEN_ROLES)->orderBy('role_id')->get(['role_id as id', 'name']),
            'can_edit' => $this->can('/users', 'edit'),
        ]);
    }

    public function userStatus(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        abort_if($id === $request->user()->id, 422, 'You cannot change the status of your own account.');
        $user = User::query()->whereNotIn('role_id', self::HIDDEN_ROLES)->findOrFail($id);
        $user->active = (int) $data['status'];
        $user->save();

        return $this->ok(['active' => (bool) $user->active], $user->active ? 'User activated.' : 'User deactivated.');
    }

    public function roles(): JsonResponse
    {
        $users = DB::table('users')->select('role_id', DB::raw('COUNT(*) as c'))->groupBy('role_id')->pluck('c', 'role_id');
        $perms = DB::table('permissions')->where('can_view', 1)->select('role_id', DB::raw('COUNT(*) as c'))->groupBy('role_id')->pluck('c', 'role_id');

        return $this->ok([
            'items' => DB::table('roles')->whereNull('deleted_at')->orderBy('role_id')->get()->map(fn ($r) => [
                'id' => (int) $r->role_id, 'name' => $r->name, 'active' => (int) $r->active === 1,
                'users' => (int) ($users[$r->role_id] ?? 0), 'modules' => (int) ($perms[$r->id] ?? 0), // permissions.role_id = roles.id
                // "2FA (Login)" switch of the role, as the web Role list.
                'two_factor_login' => (bool) ($r->two_factor_login ?? false),
            ]),
            // Master switches: TWO_FACTOR_LOGIN_ENABLED (web + app) and MOBILE_2FA_ENABLED (app).
            'two_factor_enabled' => \App\Services\TwoFactorService::enabled(),
            'mobile_two_factor_enabled' => (bool) config('mobile.two_factor_enabled', false),
        ]);
    }

    public function newsletter(Request $request): JsonResponse
    {
        $state = $request->query('state');
        $search = trim((string) $request->query('search', ''));
        $page = NewsletterSubscriber::query()
            ->when(in_array($state, array_keys(NewsletterSubscriber::STATES), true), fn ($q) => $q->state($state))
            ->when($search !== '', fn ($q) => $q->where('email', 'ilike', "%{$search}%"))
            ->latest('id')->paginate($this->perPage($request));

        return $this->ok([
            'items' => collect($page->items())->map(fn (NewsletterSubscriber $s) => [
                'id' => $s->id, 'email' => \App\Support\Pii::email($s->email), 'state' => $s->state, 'state_label' => NewsletterSubscriber::STATES[$s->state] ?? $s->state,
                'notify_upcoming_events' => (bool) $s->notify_upcoming_events,
                'subscribed_at' => $this->iso($s->subscribed_at ?? $s->created_at),
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => collect(NewsletterSubscriber::STATES)->map(fn ($l, $k) => NewsletterSubscriber::state($k)->count())->all()
                + ['total' => NewsletterSubscriber::count()],
            'states' => NewsletterSubscriber::STATES,
        ]);
    }

    public function logs(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $page = DB::table('login_histories as h')->leftJoin('users as u', 'u.id', '=', 'h.user_id')->leftJoin('roles as r', 'r.role_id', '=', 'u.role_id')
            ->when($search !== '', fn ($q) => $q->where(fn ($w) => $w->where('h.regno', 'ilike', "%{$search}%")
                ->orWhere('h.ip_address', 'ilike', "%{$search}%")->orWhere('u.full_name', 'ilike', "%{$search}%")->orWhere('u.email', 'ilike', "%{$search}%")))
            ->orderByDesc('h.id')
            ->paginate($this->perPage($request, 25), ['h.id', 'u.full_name', 'u.email', 'r.name as role', 'h.regno', 'h.ip_address', 'h.device',
                'h.browser', 'h.platform', 'h.is_success', 'h.logged_in_at', 'h.logged_out_at']);

        return $this->ok([
            'items' => collect($page->items())->map(fn ($h) => [
                'id' => (int) $h->id, 'user' => $h->full_name, 'email' => \App\Support\Pii::email($h->email), 'role' => $h->role, 'regno' => $h->regno,
                'ip_address' => $h->ip_address, 'device' => $h->device, 'browser' => $h->browser, 'platform' => $h->platform,
                'success' => (bool) $h->is_success, 'logged_in_at' => $this->iso($h->logged_in_at), 'logged_out_at' => $this->iso($h->logged_out_at),
            ])->values(),
            'meta' => $this->meta($page),
        ]);
    }

    // ------------------------------------------------------- website content

    public function cmsResources(): JsonResponse
    {
        return $this->ok(collect(self::CMS)->map(fn ($c, $key) => [
            'key' => $key, 'label' => $c[5], 'edit' => $this->can($c[1], 'edit'),
        ])->filter(fn ($r) => $this->can(self::CMS[$r['key']][1], 'view'))->values());
    }

    public function cms(Request $request, string $resource): JsonResponse
    {
        [$table, $module, $active, $title, $soft] = $this->cmsConfig($resource);
        abort_unless($this->can($module, 'view'), 403, 'You do not have permission to view this module.');
        $search = trim((string) $request->query('search', ''));
        $hasAsset = in_array($resource, ['banners', 'documents', 'gallery', 'videos', 'testimonials', 'ministers'], true);

        $q = DB::table("{$table} as x")
            ->when($hasAsset, fn ($w) => $w->leftJoin('assets as a', 'a.id', '=', 'x.assets_id'))
            ->when($soft, fn ($w) => $w->where('x.is_deleted', 0))
            ->when($search !== '', fn ($w) => $w->where("x.{$title}", 'ilike', "%{$search}%"))
            ->orderByDesc('x.id');
        $page = $q->paginate($this->perPage($request), array_filter(['x.*', $hasAsset ? 'a.url as asset_url' : null]));

        return $this->ok([
            'items' => collect($page->items())->map(fn ($r) => [
                'id' => (int) $r->id,
                'title' => (string) ($r->{$title} ?? ''),
                'subtitle' => $r->designation ?? $r->slug ?? $r->document_type ?? $r->type ?? $r->video_type ?? null,
                'image' => $hasAsset && ! empty($r->asset_url) && preg_match('/\.(jpe?g|png|webp|gif)$/i', $r->asset_url) ? $this->fileUrl($r->asset_url) : null,
                'link' => $resource === 'documents' ? ($r->document_url ?: ($r->asset_url ? $this->fileUrl($r->asset_url) : null))
                    : ($resource === 'videos' || $resource === 'gallery' ? ($r->video_url ?? null) : null),
                'active' => (int) $r->{$active} === 1,
                'updated_at' => $this->iso($r->updated_at ?? $r->created_at),
            ])->values(),
            'meta' => $this->meta($page),
            'can_edit' => $this->can($module, 'edit'),
        ]);
    }

    public function cmsStatus(Request $request, string $resource, int $id): JsonResponse
    {
        [$table, $module, $active] = $this->cmsConfig($resource);
        abort_unless($this->can($module, 'edit'), 403, 'You do not have permission to edit this module.');
        $data = $request->validate(['status' => ['required', Rule::in([0, 1, '0', '1'])]]);
        $values = [$active => (int) $data['status'], 'updated_at' => now()];
        if (in_array('updated_by', \Illuminate\Support\Facades\Schema::getColumnListing($table), true)) {
            $values['updated_by'] = $request->user()->id;
        }
        $updated = DB::table($table)->where('id', $id)->update($values);
        abort_unless($updated, 404, 'Record not found.');

        return $this->ok(['active' => (bool) $data['status']], (int) $data['status'] ? 'Published.' : 'Unpublished.');
    }

    private function cmsConfig(string $resource): array
    {
        abort_unless(isset(self::CMS[$resource]), 404, 'Unknown content type.');

        return self::CMS[$resource];
    }
}
