<?php

namespace App\Services;

use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Database\Eloquent\Builder as EloquentBuilder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Support\Facades\DB;

/**
 * Console dashboard figures shared by the web dashboard
 * (Api\V1\Console\ConsoleController::dashboard) and the mobile one
 * (Mobile\V1\Console\DashboardController).
 */
class DashboardStatsService
{
    /**
     * Same rows as the Registered Artist list: accounts with registration details.
     *
     * @template T of EloquentBuilder|QueryBuilder
     *
     * @param  T  $artists  a query on users (table name or alias "users")
     * @return T
     */
    public function withRegistration(EloquentBuilder|QueryBuilder $artists): EloquentBuilder|QueryBuilder
    {
        return $artists->where(fn ($w) => $w->whereExists(fn ($q) => $q->from('artist_registrations')->whereColumn('user_id', 'users.id'))
            ->orWhereExists(fn ($q) => $q->from('artist_group_details')->whereColumn('user_id', 'users.id'))
            ->orWhereExists(fn ($q) => $q->from('artist_institution_details')->whereColumn('user_id', 'users.id')));
    }

    /** Profile update requests submitted by artists: received (all), pending, approved, rejected. */
    public function updateRequestCounts(?User $zccViewer, ?int $countryId): array
    {
        $q = DB::table('artist_profile_revisions as r')->join('users as u', 'u.id', '=', 'r.user_id')
            // Same rows as Update Requests (ProfileUpdateController::baseQuery).
            ->whereIn('u.role_id', [5, 6, 7])->whereNotNull('r.submitted_at')
            ->whereIn('r.status', ['submitted', 'approved', 'rejected'])
            ->when($zccViewer, fn ($w) => ZccScope::apply($w, 'u', $zccViewer))
            ->when($countryId, fn ($w) => $w->where('u.country_id', $countryId));
        $by = (clone $q)->selectRaw('r.status, count(*) as c')->groupBy('r.status')->pluck('c', 'status');

        return [
            'received' => (int) $by->sum(),
            'pending'  => (int) ($by['submitted'] ?? 0),
            'approved' => (int) ($by['approved'] ?? 0),
            'rejected' => (int) ($by['rejected'] ?? 0),
        ];
    }

    /**
     * Registrations by (primary) art form: individual = art category, group = primary
     * art form, organisation = first preferred art form. Largest first.
     */
    public function registrationsByArtForm(EloquentBuilder|QueryBuilder $artists, int $total): array
    {
        $ids = (clone $artists)->select('users.id');
        if ($ids instanceof EloquentBuilder) {
            $ids = $ids->toBase();
        }
        $first = fn ($csv) => (int) strtok((string) $csv, ',');

        $forms = DB::table('artist_registrations')->whereIn('user_id', $ids)->pluck('art_form_id')
            ->concat(DB::table('artist_group_details')->whereIn('user_id', $ids)->get(['primary_art_form_id', 'art_form_id'])
                ->map(fn ($r) => $r->primary_art_form_id ?: $first($r->art_form_id)))
            ->concat(DB::table('artist_institution_details')->whereIn('user_id', $ids)->pluck('art_form_id')->map($first))
            ->map(fn ($v) => (int) $v)->filter()->countBy();

        $names = DB::table('art_forms')->whereIn('id', $forms->keys())->pluck('name', 'id');
        $rows = $forms->map(fn ($c, $id) => ['name' => $names[$id] ?? 'Other', 'count' => (int) $c])
            ->groupBy('name')->map(fn ($g, $name) => ['name' => $name, 'count' => (int) $g->sum('count')])
            ->sortByDesc('count')->values();
        $unknown = $total - (int) $rows->sum('count');
        if ($unknown > 0) {
            $rows->push(['name' => 'Not specified', 'count' => $unknown]);
        }

        return $rows->all();
    }
}
