<?php

namespace App\Http\Controllers\Api\V1\Artist;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\ArtistProfileService;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Members of an Artist Group (role 6) or Artist Organisation (role 7), module
 * /group-members. Both add Individual Artists by Registration ID or by search.
 * A Group may add active artists before the ZCC has verified them (not rejected
 * ones); an Organisation may add verified artists only.
 *
 *   GET    /artist/group-members                  members + roles
 *   GET    /artist/group-members/lookup?regno=    find an artist to add
 *   GET    /artist/group-members/search?q=&art_form=&state_id=&page=   artists by name, ID, art form or place
 *   POST   /artist/group-members                  { regno, member_role }
 *   DELETE /artist/group-members/{artistId}
 */
class GroupMemberController extends Controller
{
    use ApiResponse;

    /** verified_status of artists a Group can add: pending, verified, changes requested (not 2 = rejected). */
    private const ADDABLE = [0, 1, 3];

    /** verified_status of artists an Organisation can add: verified only. */
    private const ADDABLE_ORGANISATION = [1];

    public const MEMBER_ROLES = ['Lead Artist', 'Performer', 'Musician', 'Vocalist', 'Dancer', 'Instrumentalist', 'Technician', 'Artist Member'];

    public function __construct(private readonly BookingService $bookings) {}

    public function index(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $rows = DB::table('artist_group_members')->where('group_id', $group->id)->orderBy('id')->get();
        $info = $this->bookings->artistInfo($rows->pluck('artist_id')->all());

        $isOrg = $this->isOrganisation($group);

        return $this->success([
            'group' => ($isOrg ? null : DB::table('artist_group_details')->where('user_id', $group->id)->value('group_name')) ?: ($group->account_name ?: $group->full_name),
            'kind' => $isOrg ? 'organisation' : 'group',
            'verified_only' => $isOrg,
            'items' => $rows->map(fn ($m) => $this->member($info[$m->artist_id] ?? null) + ['member_role' => $m->member_role, 'added_at' => $m->created_at])
                ->filter(fn ($m) => isset($m['id']))->values(),
            'roles' => self::MEMBER_ROLES,
            'options' => [
                'art_forms' => DB::table('art_forms')->where('country_id', ArtistProfileService::INDIA)->where('status', 1)->where('parent_id', 0)->orderBy('sort_order')->orderBy('name')->get(['id', 'name']),
                'states' => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
            ],
        ]);
    }

    public function lookup(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $data = $request->validate(['regno' => ['required', 'string', 'max:50']]);
        $artist = $this->findArtist($data['regno'], $group);

        return $this->success(['artist' => $this->member($this->bookings->artistInfo([$artist->id])[$artist->id] ?? null)]);
    }

    /**
     * A full email or mobile number finds that artist; otherwise every word of q must match the name, stage name,
     * Registration ID, art form, city, district or state. No contact details are returned.
     */
    public function search(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $f = $request->validate([
            'q'        => ['nullable', 'string', 'max:100'],
            'art_form' => ['nullable', 'integer'],
            'state_id' => ['nullable', 'integer'],
            'page'     => ['nullable', 'integer', 'min:1'],
        ]);
        $q = trim((string) ($f['q'] ?? ''));
        if (mb_strlen($q) < 2 && empty($f['art_form']) && empty($f['state_id'])) {
            return $this->error('Please type at least 2 characters or choose a filter.', 422, 'validation_error', ['q' => ['Please type at least 2 characters or choose a filter.']]);
        }
        $like = fn (string $s) => '%'.addcslashes($s, '\\%_').'%';

        $query = DB::table('users as u')
            ->leftJoin('artist_registrations as ar', 'ar.user_id', '=', 'u.id')
            ->leftJoin('art_forms as af', 'af.id', '=', 'ar.art_form_id')
            ->leftJoin('art_forms as sub', 'sub.id', '=', 'ar.subgenre_id')
            ->leftJoin('states as s', 's.id', '=', 'u.state')
            ->leftJoin('districts as d', 'd.id', '=', 'u.district')
            ->where('u.role_id', 5)->where('u.active', 1)->whereIn('u.verified_status', $this->addable($group))->whereNotNull('u.regno')
            ->when($f['art_form'] ?? null, fn ($w, $id) => $w->where('ar.art_form_id', $id))
            ->when($f['state_id'] ?? null, fn ($w, $id) => $w->where('u.state', $id));
        // Email and mobile are encrypted (DPDP): they match the full value only, through their blind index.
        if (filter_var($q, FILTER_VALIDATE_EMAIL)) {
            $query->where('u.email', $q);
        } elseif ($mobiles = $this->mobileForms($q)) {
            $query->whereIn('u.mobile', $mobiles);
        } else foreach (array_slice(preg_split('/[\s,]+/u', $q, -1, PREG_SPLIT_NO_EMPTY), 0, 6) as $word) {
            $query->where(function ($w) use ($word, $like) {
                foreach (['u.full_name', 'ar.stage_name', 'u.regno', 'af.name', 'sub.name', 'u.city', 'd.DistrictName', 's.StateName'] as $col) {
                    $w->orWhere($col, 'ilike', $like($word));
                }
            });
        }

        // Exact Registration ID first, then names that start with / contain the text, then matches on place or art form.
        $page = $query->select('u.id')
            ->orderByRaw('CASE WHEN UPPER(u.regno) = ? THEN 0 WHEN u.full_name ILIKE ? THEN 1 WHEN u.full_name ILIKE ? OR ar.stage_name ILIKE ? THEN 2 ELSE 3 END', [mb_strtoupper($q), mb_substr($like($q), 1), $like($q), $like($q)])
            ->orderBy('u.full_name')->orderBy('u.id')
            ->paginate(8, ['*'], 'page', (int) ($f['page'] ?? 1));
        $ids = collect($page->items())->pluck('id');
        $info = $this->bookings->artistInfo($ids->all());
        $members = DB::table('artist_group_members')->where('group_id', $group->id)->whereIn('artist_id', $ids)->pluck('artist_id')->flip();

        return $this->success([
            'items' => $ids->map(fn ($id) => $this->member($info[$id] ?? null) + ['is_member' => isset($members[$id])])->filter(fn ($a) => isset($a['id']))->values(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $data = $request->validate([
            'regno' => ['required', 'string', 'max:50'],
            'member_role' => ['required', Rule::in(self::MEMBER_ROLES)],
        ], [], ['regno' => 'Artist Registration ID']);
        $artist = $this->findArtist($data['regno'], $group);
        $label = $this->label($group);
        if (DB::table('artist_group_members')->where('group_id', $group->id)->where('artist_id', $artist->id)->exists()) {
            return $this->error("This artist is already a member of your {$label}.", 422, 'validation_error', ['regno' => ["This artist is already a member of your {$label}."]]);
        }
        DB::table('artist_group_members')->insert([
            'group_id' => $group->id, 'artist_id' => $artist->id, 'member_role' => $data['member_role'],
            'created_at' => now(), 'updated_at' => now(),
        ]);

        return $this->success(null, "Artist added to your {$label}.", 201);
    }

    public function destroy(Request $request, int $artistId): JsonResponse
    {
        $group = $this->group($request);
        DB::table('artist_group_members')->where('group_id', $group->id)->where('artist_id', $artistId)->delete();

        return $this->success(null, 'Member removed from your '.$this->label($group).'.');
    }

    private function group(Request $request): User
    {
        $user = $request->user();
        abort_unless($user && in_array((int) $user->role_id, [6, 7], true), 403, 'Members are available to Artist Group and Artist Organisation accounts only.');

        return $user;
    }

    /**
     * A typed Indian mobile number (+91 / 0 / spaces / dashes allowed) in the forms it is stored in,
     * since an encrypted value can only be matched exactly; [] when $q is not a mobile number.
     *
     * @return string[]
     */
    private function mobileForms(string $q): array
    {
        if (! preg_match('/^[+\d\s()-]+$/', $q)) {
            return [];
        }
        $digits = preg_replace('/\D/', '', $q);
        $digits = preg_replace('/^(?:91|0)(?=\d{10}$)/', '', $digits);
        if (! preg_match('/^[6-9]\d{9}$/', $digits)) {
            return [];
        }
        $dashed = substr($digits, 0, 3).'-'.substr($digits, 3, 3).'-'.substr($digits, 6);

        return [$digits, '0'.$digits, '91'.$digits, '+91'.$digits, '+91 '.$digits, $dashed, substr($digits, 0, 5).' '.substr($digits, 5)];
    }

    private function isOrganisation(User $group): bool
    {
        return (int) $group->role_id === 7;
    }

    /** @return int[] */
    private function addable(User $group): array
    {
        return $this->isOrganisation($group) ? self::ADDABLE_ORGANISATION : self::ADDABLE;
    }

    private function label(User $group): string
    {
        return $this->isOrganisation($group) ? 'organisation' : 'group';
    }

    /** Active Individual Artist with this Registration ID that this account may add (see addable()). */
    private function findArtist(string $regno, User $group): User
    {
        $artist = User::query()->where('role_id', 5)->where('active', 1)->whereIn('verified_status', $this->addable($group))
            ->whereRaw('UPPER(regno) = ?', [mb_strtoupper(trim($regno))])->first();
        abort_unless($artist, 404, $this->isOrganisation($group)
            ? 'No verified individual artist was found with this Registration ID. Only artists verified by their ZCC can be added.'
            : 'No individual artist was found with this Registration ID. Please check the ID and try again.');

        return $artist;
    }

    private function member(?array $a): array
    {
        return $a ? collect($a)->only(['id', 'name', 'regno', 'location', 'art_forms', 'photo', 'verified_status'])->all() : [];
    }
}
