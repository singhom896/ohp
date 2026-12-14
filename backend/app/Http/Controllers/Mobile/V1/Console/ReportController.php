<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * GET console/reports: Reports & MIS for the app. Computed here from the live
 * tables; artist figures are limited to the viewer's scope (a ZCC official
 * sees only the member States / UTs of the centre).
 */
class ReportController extends MobileController
{
    use ConsoleAccess;

    public function __invoke(Request $request): JsonResponse
    {
        $artists = $this->scopeArtists(DB::table('users')->whereIn('users.role_id', self::ARTIST_ROLES));
        $rows = (clone $artists)->select('users.role_id', 'users.verified_status', DB::raw('COUNT(*) as c'))
            ->groupBy('users.role_id', 'users.verified_status')->get();
        $sum = fn (?int $role, ?int $st) => (int) $rows->filter(fn ($r) => ($role === null || (int) $r->role_id === $role)
            && ($st === null || (int) $r->verified_status === $st))->sum('c');

        $byState = (clone $artists)->leftJoin('states as s', 's.id', '=', 'users.state')
            ->select(DB::raw("COALESCE(s.\"StateName\", 'Not given') as name"), DB::raw('COUNT(*) as total'),
                DB::raw('SUM(CASE WHEN users.verified_status = 1 THEN 1 ELSE 0 END) as accredited'))
            ->groupBy(DB::raw("COALESCE(s.\"StateName\", 'Not given')"))->orderByDesc('total')->limit(40)->get()
            ->map(fn ($r) => ['name' => $r->name, 'total' => (int) $r->total, 'accredited' => (int) $r->accredited]);

        // Booking activity of the artists in scope.
        $scopedIds = (clone $artists)->select('users.id');
        $matches = DB::table('booking_matches as m')->join('booking_requirements as r', 'r.id', '=', 'm.requirement_id')
            ->where('r.status', '!=', 'draft')->whereIn('m.artist_id', $scopedIds);

        $from = now()->startOfMonth()->subMonths(11);
        $reg = (clone $artists)->where('users.created_at', '>=', $from)
            ->selectRaw("to_char(users.created_at, 'YYYY-MM') as m, COUNT(*) as c")->groupBy(DB::raw("to_char(users.created_at, 'YYYY-MM')"))->pluck('c', 'm');
        $book = (clone $matches)->whereNotNull('m.booked_at')->where('m.booked_at', '>=', $from)
            ->selectRaw("to_char(m.booked_at, 'YYYY-MM') as mo, COUNT(*) as c")->groupBy(DB::raw("to_char(m.booked_at, 'YYYY-MM')"))->pluck('c', 'mo');

        return $this->ok([
            'scope' => $this->isZcc() ? 'zcc' : ((int) $request->user()->role_id === 4 ? 'country' : 'national'),
            'totals' => [
                'registered' => $sum(null, null),
                'accredited' => $sum(null, 1),
                'under_review' => $sum(null, 0),
                'not_approved' => $sum(null, 2),
                'changes_requested' => $sum(null, 3),
                'engagement_requests' => (clone $matches)->whereNotNull('m.invited_at')->count(),
                'interested' => (clone $matches)->where('m.interest', 'interested')->count(),
                'bookings' => (clone $matches)->whereIn('m.booking_status', ['confirmed', 'completed'])->count(),
                'completed' => (clone $matches)->where('m.booking_status', 'completed')->count(),
                'partners' => DB::table('users')->where('role_id', self::PARTNER_ROLE)->count(),
                'live_opportunities' => DB::table('booking_requirements')->whereIn('status', ['open', 'booked'])
                    ->whereDate('event_date', '>=', now()->toDateString())->count(),
            ],
            'by_type' => collect(self::TYPE_LABELS)->map(fn ($label, $role) => [
                'type' => $label, 'total' => $sum($role, null), 'accredited' => $sum($role, 1),
                'under_review' => $sum($role, 0), 'not_approved' => $sum($role, 2),
            ])->values(),
            'by_state' => $byState,
            'trend' => collect(range(11, 0))->map(function ($i) use ($reg, $book) {
                $m = now()->startOfMonth()->subMonths($i)->format('Y-m');

                return ['month' => $m, 'registrations' => (int) ($reg[$m] ?? 0), 'bookings' => (int) ($book[$m] ?? 0)];
            })->values(),
        ]);
    }
}
