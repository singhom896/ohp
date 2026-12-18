<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Audit Trail -> Activity Log (DPDP accountability). Read-only, server-side
 * paginated. Filters: event, area, actor (user id or exact email), subject id,
 * date range, free text on description / IP.
 */
class ActivityLogController extends Controller
{
    use ApiResponse;

    public const EVENTS = ['created', 'updated', 'deleted', 'viewed', 'kyc_opened', 'erased'];

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $actor = trim((string) $request->query('actor', ''));
        $event = (string) $request->query('event', '');
        $area = trim((string) $request->query('area', ''));
        $from = $this->date($request->query('from'));
        $to = $this->date($request->query('to'));

        $q = DB::table('activity_logs as l')
            ->leftJoin('users as u', 'u.id', '=', 'l.user_id')
            ->leftJoin('roles as r', 'r.role_id', '=', 'l.role')
            ->when(in_array($event, self::EVENTS, true), fn ($q) => $q->where('l.event', $event))
            ->when($area !== '', fn ($q) => $q->where('l.area', $area))
            ->when($request->filled('subject_id') && ctype_digit((string) $request->query('subject_id')), fn ($q) => $q->where('l.subject_id', (int) $request->query('subject_id')))
            ->when($actor !== '', function ($q) use ($actor) {
                // Actor by account id, or by exact e-mail (email is encrypted: blind-index match).
                ctype_digit($actor) ? $q->where('l.user_id', (int) $actor) : $q->where('u.email', $actor);
            })
            ->when($from, fn ($q) => $q->where('l.created_at', '>=', $from.' 00:00:00'))
            ->when($to, fn ($q) => $q->where('l.created_at', '<=', $to.' 23:59:59'))
            ->when($search !== '', function ($q) use ($search) {
                $like = '%'.$search.'%';
                $q->where(fn ($w) => $w->where('l.description', 'ilike', $like)->orWhere('l.ip_address', 'like', $like)->orWhere('u.full_name', 'ilike', $like));
            });

        $page = $q->orderByDesc('l.id')
            ->select('l.*', 'u.full_name as actor_name', 'u.email as actor_email', 'r.name as role_name')
            ->paginate(min(100, max(10, $request->integer('per_page', 25))));

        return $this->success([
            'items' => collect($page->items())->map(fn ($l) => [
                'id' => $l->id,
                'created_at' => \Illuminate\Support\Carbon::parse($l->created_at)->toIso8601String(),
                'event' => $l->event,
                'area' => $l->area,
                'subject_id' => $l->subject_id,
                'description' => $l->description,
                'properties' => $l->properties ? json_decode($l->properties, true) : null,
                'method' => $l->method,
                'route' => $l->route,
                'ip_address' => $l->ip_address,
                'user_agent' => $l->user_agent,
                'actor_id' => $l->user_id,
                'actor' => $l->actor_name,
                'actor_email' => \App\Support\Pii::email($l->actor_email),
                'role' => $l->role_name,
            ]),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ],
            'filters' => [
                'events' => self::EVENTS,
                'areas' => DB::table('activity_logs')->whereNotNull('area')->distinct()->orderBy('area')->pluck('area'),
            ],
        ]);
    }

    private function date(mixed $value): ?string
    {
        return is_string($value) && preg_match('/^\d{4}-\d{2}-\d{2}$/', $value) ? $value : null;
    }
}
