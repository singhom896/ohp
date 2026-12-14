<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\DashboardStatsService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * GET console/dashboard: mobile dashboard for Admin, Ministry, Department and
 * ZCC accounts. All figures are computed here from the live tables, limited
 * to the viewer's scope (ZCC: own member States / UTs).
 */
class DashboardController extends MobileController
{
    use ConsoleAccess;

    public function __invoke(Request $request, DashboardStatsService $stats): JsonResponse
    {
        $user = $request->user()->loadMissing('role');
        abort_unless(in_array(self::appFor((int) $user->role_id), ['admin', 'zcc'], true), 403, 'The console dashboard is available to staff accounts only.');

        // Same rows as the Registered Artist list (accounts with registration details), as the web dashboard.
        $artists = $stats->withRegistration($this->scopeArtists(DB::table('users')->whereIn('users.role_id', self::ARTIST_ROLES)));
        $byStatus = (clone $artists)->select('verified_status', DB::raw('COUNT(*) as c'))->groupBy('verified_status')->pluck('c', 'verified_status');
        $byType = (clone $artists)->select('role_id', DB::raw('COUNT(*) as c'))->groupBy('role_id')->pluck('c', 'role_id');
        $total = (int) $byStatus->sum();

        $updates = DB::table('artist_profile_revisions as r')->join('users as u', 'u.id', '=', 'r.user_id')
            ->where('r.status', 'submitted')->whereNotNull('r.submitted_at');
        $updates = $this->scopeArtists($updates, 'u');

        $country = $this->scopedCountry();
        $events = DB::table('events')->where('is_deleted', 0)->when($country, fn ($q) => $q->where('country_id', $country));

        $today = now()->toDateString();
        $requirements = DB::table('booking_requirements')->where('status', '!=', 'draft');
        $start = now()->startOfMonth()->subMonths(5);
        $trendRows = (clone $artists)->where('users.created_at', '>=', $start)
            ->selectRaw("to_char(users.created_at, 'YYYY-MM') as m, COUNT(*) as c")
            ->groupBy(DB::raw("to_char(users.created_at, 'YYYY-MM')"))->pluck('c', 'm');

        $zcc = $this->isZcc() ? ZccScope::centre($user) : null;

        return $this->ok([
            'name' => $user->full_name ?: $user->firstname,
            'role' => $user->role?->name,
            'app' => self::appFor((int) $user->role_id),
            'zcc' => $zcc ? [
                'code' => $zcc->code,
                'name' => $zcc->name,
                'headquarters' => $zcc->headquarters,
                // Photo of the centre's building (ZCC master): each ZCC sees its own.
                'building_photo' => $this->uploadUrl($zcc->building_photo),
                'states' => DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')
                    ->where('z.zcc_id', $zcc->id)->orderBy('s.StateName')->pluck('s.StateName'),
            ] : null,
            'zcc_unlinked' => $this->isZcc() && ! $zcc,
            'artists' => [
                'total' => $total,
                'pending' => (int) ($byStatus[0] ?? 0),
                'approved' => (int) ($byStatus[1] ?? 0),
                'rejected' => (int) ($byStatus[2] ?? 0),
                'changes_requested' => (int) ($byStatus[3] ?? 0),
                'approval_rate' => $total ? round(((int) ($byStatus[1] ?? 0)) / $total * 100, 1) : null,
                'individual' => (int) ($byType[5] ?? 0),
                'group' => (int) ($byType[6] ?? 0),
                'institution' => (int) ($byType[7] ?? 0),
                'new_this_month' => (clone $artists)->where('users.created_at', '>=', now()->startOfMonth())->count(),
            ],
            'pending_updates' => (clone $updates)->count(),
            // Profile update requests received / pending / approved / rejected (same scope as the artists).
            'update_requests' => $stats->updateRequestCounts($this->isZcc() ? $user : null, $this->isZcc() ? null : $this->scopedCountry()),
            // Registrations by (primary) art form, largest first.
            'by_art_form' => $stats->registrationsByArtForm($artists, $total),
            'events' => [
                'total' => (clone $events)->count(),
                'upcoming' => (clone $events)->where('event_date', '>=', now()->startOfDay())->count(),
            ],
            'opportunities' => [
                'live' => (clone $requirements)->whereIn('status', ['open', 'booked'])->whereDate('event_date', '>=', $today)->count(),
                'total' => (clone $requirements)->count(),
                'bookings' => DB::table('booking_matches')->whereIn('booking_status', ['confirmed', 'completed'])->count(),
            ],
            'partners' => [
                'total' => DB::table('users')->where('role_id', self::PARTNER_ROLE)->count(),
                'verified' => DB::table('engagement_partner_profiles')->whereNotNull('verified_at')->count(),
            ],
            'trend' => collect(range(5, 0))->map(function ($i) use ($trendRows) {
                $m = now()->startOfMonth()->subMonths($i)->format('Y-m');

                return ['month' => $m, 'registrations' => (int) ($trendRows[$m] ?? 0)];
            })->values(),
            'recent' => $this->scopeArtists(DB::table('users')->whereIn('users.role_id', self::ARTIST_ROLES))
                ->orderByDesc('users.created_at')->limit(5)
                ->get(['users.id', 'users.full_name', 'users.account_name', 'users.regno', 'users.role_id', 'users.verified_status', 'users.created_at'])
                ->map(fn ($u) => [
                    'id' => (int) $u->id,
                    'name' => $u->account_name ?: $u->full_name,
                    'regno' => $u->regno,
                    'type' => self::TYPE_LABELS[(int) $u->role_id] ?? null,
                    'verified_status' => (int) $u->verified_status,
                    'created_at' => $this->iso($u->created_at),
                ]),
        ]);
    }
}
