<?php

namespace App\Support;

use App\Models\User;
use App\Models\ZonalCulturalCentre;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

/**
 * Zone-based access for Zonal Cultural Centre officials (role 8).
 *
 * A ZCC official sees and manages only artists whose State / UT is a member
 * State of their ZCC (zcc_states). The artist's State is users.state
 * (states.id, from registration / My Profile); older admin-created or imported
 * records only have users.region_id (art_regions.id), used as the fallback.
 * States can belong to several ZCCs, so more than one ZCC may manage an artist.
 * An artist transferred to another ZCC (accepted ZCC transfer, users.assigned_zcc_id)
 * is managed only by that ZCC, whatever the State.
 *
 * Reviewing institutions (CCRT, Kalakshetra, NSD, SNA: zonal_cultural_centres.kind
 * = 'institution', no member States): an artist who chooses one in My Profile
 * (users.preferred_zcc_id) is reviewed only by it, not by the State's ZCC.
 * Their officials are role-8 users too (users.zcc_id = the institution).
 *
 * A ZCC account that is not linked to a ZCC (users.zcc_id null) sees no artists.
 * Every other role is unaffected by this class.
 */
final class ZccScope
{
    public const ROLE = 8;

    /** Cultural Centre accounts (CCRT, Kalakshetra, NSD, SNA): own role, same working as ZCC accounts. */
    public const CC_ROLE = 12;

    /** Every role that works as a ZCC account (zone / institution scoped review). */
    public const ROLES = [self::ROLE, self::CC_ROLE];

    /** @var array<int, array{states: int[], regions: int[]}> */
    private static array $coverage = [];

    /** @var int[]|null active reviewing institutions (kind = 'institution') */
    private static ?array $institutions = null;

    /** Active reviewing institutions (CCRT, Kalakshetra, NSD, SNA), in order: [{id, code, name, headquarters}]. */
    public static function institutions(): Collection
    {
        return DB::table('zonal_cultural_centres')->where('kind', 'institution')->where('status', 1)
            ->orderBy('position')->get(['id', 'code', 'name', 'headquarters'])
            ->map(fn ($z) => ['id' => (int) $z->id, 'code' => $z->code, 'name' => $z->name, 'headquarters' => $z->headquarters]);
    }

    /** Is this centre an (active) reviewing institution rather than a Zonal Cultural Centre? */
    public static function isInstitution(mixed $id): bool
    {
        self::$institutions ??= self::institutions()->pluck('id')->all();

        return $id && in_array((int) $id, self::$institutions, true);
    }

    public static function isZcc(?User $user = null): bool
    {
        $user ??= Auth::user();

        return $user && in_array((int) $user->role_id, self::ROLES, true);
    }

    public static function zccId(?User $user = null): ?int
    {
        $user ??= Auth::user();

        return $user && $user->zcc_id ? (int) $user->zcc_id : null;
    }

    public static function centre(?User $user = null): ?ZonalCulturalCentre
    {
        $id = self::zccId($user);

        return $id ? ZonalCulturalCentre::query()->find($id) : null;
    }

    /** Member state ids (states.id) and region ids (art_regions.id) of a ZCC. */
    public static function coverage(?int $zccId): array
    {
        if (! $zccId) {
            return ['states' => [], 'regions' => []];
        }

        return self::$coverage[$zccId] ??= (function () use ($zccId) {
            $rows = DB::table('zcc_states')->where('zcc_id', $zccId)->get(['state_id', 'region_id']);

            return [
                'states'  => $rows->pluck('state_id')->filter()->map(fn ($v) => (int) $v)->values()->all(),
                'regions' => $rows->pluck('region_id')->filter()->map(fn ($v) => (int) $v)->values()->all(),
            ];
        })();
    }

    /**
     * Limit an artist (users) query to the signed-in ZCC official's zone.
     * Works with Eloquent and query builders. No-op for other roles.
     *
     * @template T
     * @param  T  $query
     * @return T
     */
    public static function apply($query, string $alias = 'users', ?User $viewer = null)
    {
        $viewer ??= Auth::user();
        if (! self::isZcc($viewer)) {
            return $query;
        }

        $zccId = self::zccId($viewer);
        // Reviewing institution: only the artists who chose it (or were transferred to it).
        if (self::isInstitution($zccId)) {
            return $query->where(fn ($w) => $w->where("{$alias}.assigned_zcc_id", $zccId)
                ->orWhere(fn ($p) => $p->whereNull("{$alias}.assigned_zcc_id")->where("{$alias}.preferred_zcc_id", $zccId)));
        }

        $cov = self::coverage($zccId);
        if (! $cov['states'] && ! $cov['regions']) {
            return $query->whereRaw('1 = 0');
        }

        return $query->where(function ($top) use ($alias, $cov, $zccId) {
            // Transferred to this ZCC (accepted ZCC transfer): managed here whatever the State.
            $top->where("{$alias}.assigned_zcc_id", $zccId)
                ->orWhere(function ($byState) use ($alias, $cov, $zccId) {
                    $byState->whereNull("{$alias}.assigned_zcc_id")
                        ->where(function ($w) use ($alias, $cov) {
                            $w->whereIn("{$alias}.state", $cov['states'] ?: [-1])
                                ->orWhere(fn ($r) => $r->whereNull("{$alias}.state")->whereIn("{$alias}.region_id", $cov['regions'] ?: [-1]));
                        })
                        // A State shared by several ZCCs: the artist may have chosen one of them.
                        ->where(fn ($w) => $w->whereNull("{$alias}.preferred_zcc_id")->orWhere("{$alias}.preferred_zcc_id", $zccId));
                });
        });
    }

    /** ZCCs whose member States include this State / UT: [{id, code, name, headquarters}]. */
    public static function centresForState(?int $stateId): Collection
    {
        if (! $stateId) {
            return collect();
        }

        return DB::table('zcc_states as zs')->join('zonal_cultural_centres as z', 'z.id', '=', 'zs.zcc_id')
            ->where('zs.state_id', $stateId)->where('z.status', 1)
            ->distinct()->orderBy('z.position')->get(['z.id', 'z.code', 'z.name', 'z.headquarters', 'z.position'])
            ->map(fn ($z) => ['id' => (int) $z->id, 'code' => $z->code, 'name' => $z->name, 'headquarters' => $z->headquarters]);
    }

    /**
     * The artist's chosen reviewer: a reviewing institution (any State), or one of
     * the ZCCs that share the State (kept only while it still covers the State).
     */
    public static function preferredFor(?int $stateId, mixed $zccId): ?int
    {
        $zccId = (int) $zccId;
        if ($zccId && self::isInstitution($zccId)) {
            return $zccId;
        }
        if (! $zccId || ! $stateId) {
            return null;
        }
        $ids = self::centresForState($stateId)->pluck('id')->all();

        return count($ids) > 1 && in_array($zccId, $ids, true) ? $zccId : null;
    }

    /** May this viewer manage this artist? Always true for non-ZCC roles. */
    public static function canAccess(object $artist, ?User $viewer = null): bool
    {
        $viewer ??= Auth::user();
        if (! self::isZcc($viewer)) {
            return true;
        }

        return in_array(self::zccId($viewer), self::zccIdsFor($artist), true);
    }

    public static function authorize(object $artist, ?User $viewer = null): void
    {
        abort_unless(self::canAccess($artist, $viewer), 403, self::isInstitution(self::zccId($viewer))
            ? 'This artist is not assigned to your organisation for verification.'
            : 'This artist is not assigned to your Zonal Cultural Centre.');
    }

    /**
     * May this viewer open the artist read-only? As canAccess(), plus a ZCC that was
     * asked to take the artist over (pending ZCC transfer) so it can decide on it.
     */
    public static function canView(object $artist, ?User $viewer = null): bool
    {
        $viewer ??= Auth::user();

        return self::canAccess($artist, $viewer)
            || (self::isZcc($viewer) && isset($artist->id) && self::zccId($viewer)
                && DB::table('zcc_transfers')->where('user_id', $artist->id)->where('to_zcc_id', self::zccId($viewer))->where('status', 'pending')->exists());
    }

    public static function authorizeView(object $artist, ?User $viewer = null): void
    {
        abort_unless(self::canView($artist, $viewer), 403, 'This artist is not assigned to your organisation.');
    }

    /**
     * ZCC ids that manage the artist: the ZCC it was transferred to, otherwise
     * the ZCCs whose member States include the artist's State / UT.
     */
    public static function zccIdsFor(object $artist): array
    {
        $state = $artist->state ?? null;
        $region = $artist->region_id ?? null;
        $preferred = $artist->preferred_zcc_id ?? null;
        $assigned = $artist->assigned_zcc_id ?? null;
        $loaded = fn (string $col) => $artist instanceof User
            ? array_key_exists($col, $artist->getAttributes())
            : property_exists($artist, $col);
        // A partially loaded model / row: read the location columns.
        if (isset($artist->id) && (($state === null && $region === null) || ! $loaded('preferred_zcc_id') || ! $loaded('assigned_zcc_id'))) {
            $row = DB::table('users')->where('id', $artist->id)->first(['state', 'region_id', 'preferred_zcc_id', 'assigned_zcc_id']);
            [$state, $region, $preferred, $assigned] = [$row->state ?? null, $row->region_id ?? null, $row->preferred_zcc_id ?? null, $row->assigned_zcc_id ?? null];
        }
        // Transferred to another ZCC (accepted ZCC transfer).
        if ($assigned) {
            return [(int) $assigned];
        }
        // The artist chose a reviewing institution (CCRT, Kalakshetra, NSD, SNA).
        if ($preferred && self::isInstitution($preferred)) {
            return [(int) $preferred];
        }
        // The artist chose one of the ZCCs that share the State / UT.
        if ($preferred && $state && self::preferredFor((int) $state, $preferred)) {
            return [(int) $preferred];
        }

        $q = DB::table('zcc_states');
        if ($state) {
            $q->where('state_id', (int) $state);
        } elseif ($region) {
            $q->where('region_id', (int) $region);
        } else {
            return [];
        }

        return $q->distinct()->pluck('zcc_id')->map(fn ($v) => (int) $v)->all();
    }

    /** Name of the (first) ZCC that reviews this artist, e.g. "North Central Zone Cultural Centre". */
    public static function nameFor(object $artist): ?string
    {
        $ids = self::zccIdsFor($artist);

        return $ids ? ZonalCulturalCentre::query()->whereIn('id', $ids)->orderBy('position')->value('name') : null;
    }

    /** Active ZCC officials responsible for this artist (for review notifications). */
    public static function officialsFor(object $artist): Collection
    {
        $ids = self::zccIdsFor($artist);

        return $ids
            ? User::query()->whereIn('role_id', self::ROLES)->where('active', 1)->whereIn('zcc_id', $ids)->get()
            : collect();
    }

    /** Matching art_regions.id for a states.id (same State / UT name). */
    public static function regionForState(?int $stateId): ?int
    {
        if (! $stateId) {
            return null;
        }
        $id = DB::table('zcc_states')->where('state_id', $stateId)->whereNotNull('region_id')->value('region_id');
        if ($id) {
            return (int) $id;
        }
        $name = DB::table('states')->where('id', $stateId)->value('StateName');

        return $name ? ((int) DB::table('art_regions')->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->value('id') ?: null) : null;
    }

    /** For tests / long-running workers. */
    public static function flush(): void
    {
        self::$coverage = [];
        self::$institutions = null;
    }
}
