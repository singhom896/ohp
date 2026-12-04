<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/**
 * Art / Performance Centres (console module /art-centres, artist module /performance-centres).
 *
 * A ZCC official (role 8) adds and manages the centres in the member States / UTs
 * of the own ZCC (zcc_states, App\Support\ZccScope); the Ministry / Admin manage
 * every centre. Artists see the active centres, their own State first.
 *
 *   GET    /art-centres                   console list
 *   GET    /art-centres/options           centre types + States the user may choose
 *   GET    /art-centres/districts?state_id=
 *   POST   /art-centres                   create (multipart: photo)
 *   GET    /art-centres/{id}
 *   POST   /art-centres/{id}              update
 *   PATCH  /art-centres/{id}/status
 *   DELETE /art-centres/{id}
 *   GET    /artist/art-centres            active centres for artists (?state_id=&district_id=&type=&q=)
 */
class ArtCentreController extends Controller
{
    use ApiResponse, ConsoleScope;

    public const TYPES = [
        'Auditorium / Performance Hall',
        'Open-Air Theatre / Amphitheatre',
        'Art Centre / Cultural Complex',
        'Rehearsal / Practice Space',
        'Art Gallery / Exhibition Hall',
        'Training / Workshop Centre',
        'Community Hall',
        'Other',
    ];

    public function index(): JsonResponse
    {
        $items = $this->scoped()->orderBy('s.StateName')->orderBy('c.name')->get()->map(fn ($c) => $this->present($c));

        return $this->success(['items' => $items]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->present($this->find($id))]);
    }

    public function options(): JsonResponse
    {
        $states = DB::table('states')
            ->when(ZccScope::isZcc(), fn ($q) => $q->whereIn('id', $this->zccStates() ?: [-1]))
            ->orderBy('StateName')->get(['id', 'StateName as name']);

        return $this->success([
            'types'  => array_map(fn ($t) => ['value' => $t, 'label' => $t], self::TYPES),
            'states' => $states,
            'zcc'    => ZccScope::isZcc() ? ZccScope::centre()?->name : null,
        ]);
    }

    public function districts(Request $request): JsonResponse
    {
        $stateId = (int) $request->query('state_id');

        return $this->success(['districts' => $this->districtsOf($stateId)]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, $this->find($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $this->find($id);
        DB::table('art_centres')->where('id', $id)->update(['status' => (int) $data['status'], 'updated_by' => Auth::id(), 'updated_at' => now()]);

        return $this->success(['status' => (int) $data['status']], $data['status'] ? 'Centre is now visible to artists.' : 'Centre hidden from artists.');
    }

    public function destroy(int $id): JsonResponse
    {
        $c = $this->find($id);
        DB::table('art_centres')->where('id', $id)->delete();
        if ($c->photo) {
            Storage::disk('public_uploads')->delete($c->photo);
        }

        return $this->success(null, 'Centre deleted successfully.');
    }

    /** Artists: active centres, filtered; defaults to the artist's own State. */
    public function forArtist(Request $request): JsonResponse
    {
        $own = (int) (Auth::user()?->state ?? 0) ?: null;
        $stateId = $request->has('state_id') ? ((int) $request->query('state_id') ?: null) : $own;
        $districtId = (int) $request->query('district_id') ?: null;
        $type = $request->query('type');
        $search = trim((string) $request->query('q', ''));

        $items = $this->base()->where('c.status', 1)
            ->when($stateId, fn ($q) => $q->where('c.state_id', $stateId))
            ->when($districtId, fn ($q) => $q->where('c.district_id', $districtId))
            ->when(in_array($type, self::TYPES, true), fn ($q) => $q->where('c.centre_type', $type))
            ->when($search !== '', function ($q) use ($search) {
                $like = '%'.mb_strtolower($search).'%';
                $q->where(fn ($w) => $w->whereRaw('LOWER(c.name) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(c.city) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(c.address) LIKE ?', [$like]));
            })
            ->orderBy('s.StateName')->orderBy('c.name')->limit(300)->get()
            ->map(fn ($c) => $this->presentPublic($c));

        // States that have at least one active centre (filter box).
        $states = DB::table('art_centres as c')->join('states as s', 's.id', '=', 'c.state_id')
            ->where('c.status', 1)->groupBy('s.id', 's.StateName')->orderBy('s.StateName')
            ->get(['s.id', 's.StateName as name', DB::raw('COUNT(*) as total')]);

        return $this->success([
            'items'     => $items,
            'states'    => $states,
            'districts' => $stateId ? $this->districtsOf($stateId) : [],
            'types'     => self::TYPES,
            'filters'   => ['state_id' => $stateId, 'district_id' => $districtId, 'type' => $type, 'q' => $search],
            'own_state' => $own,
        ]);
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        $data = $request->validate([
            'name'           => ['required', 'string', 'max:200'],
            'centre_type'    => ['required', Rule::in(self::TYPES)],
            'state_id'       => ['required', 'integer', 'exists:states,id'],
            'district_id'    => ['nullable', 'integer'],
            'city'           => ['nullable', 'string', 'max:100'],
            'address'        => ['required', 'string', 'max:500'],
            'pincode'        => ['nullable', 'digits:6'],
            'capacity'       => ['nullable', 'integer', 'min:1', 'max:1000000'],
            'facilities'     => ['nullable', 'string', 'max:2000'],
            'description'    => ['nullable', 'string', 'max:5000'],
            'contact_person' => ['nullable', 'string', 'max:150'],
            'contact_mobile' => ['nullable', 'regex:/^[6-9]\d{9}$/'],
            'contact_email'  => ['nullable', 'email', 'max:191'],
            'map_url'        => ['nullable', 'url:http,https', 'max:2048'],
            'photo'          => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'status'         => ['required', 'in:0,1'],
        ], [
            'name.required'        => 'Enter the name of the centre.',
            'centre_type.required' => 'Select the type of centre.',
            'state_id.required'    => 'Select the State / UT.',
            'address.required'     => 'Enter the address of the centre.',
            'pincode.digits'       => 'Enter a 6-digit PIN code.',
            'contact_mobile.regex' => 'Enter a valid 10-digit mobile number.',
            'map_url.url'          => 'Enter a full link starting with https://',
            'photo.max'            => 'Please upload a photo smaller than or equal to 5 MB.',
        ]);

        $stateId = (int) $data['state_id'];
        // A ZCC adds centres only in the member States / UTs of the own ZCC.
        if (ZccScope::isZcc()) {
            abort_unless(in_array($stateId, $this->zccStates(), true), 422, 'You can add centres only in the States / UTs of your Zonal Cultural Centre.');
        }
        $districtId = ! empty($data['district_id']) ? (int) $data['district_id'] : null;
        if ($districtId) {
            abort_unless(collect($this->districtsOf($stateId))->contains('id', $districtId), 422, 'The district does not belong to the selected State / UT.');
        }

        $row = [
            'name'           => trim($data['name']),
            'centre_type'    => $data['centre_type'],
            'state_id'       => $stateId,
            'district_id'    => $districtId,
            'city'           => $data['city'] ?? null,
            'address'        => trim($data['address']),
            'pincode'        => $data['pincode'] ?? null,
            'capacity'       => $data['capacity'] ?? null,
            'facilities'     => $data['facilities'] ?? null,
            'description'    => $data['description'] ?? null,
            'contact_person' => $data['contact_person'] ?? null,
            'contact_mobile' => $data['contact_mobile'] ?? null,
            'contact_email'  => $data['contact_email'] ?? null,
            'map_url'        => $data['map_url'] ?? null,
            'status'         => (int) $data['status'],
            'updated_by'     => Auth::id(),
            'updated_at'     => now(),
        ];
        if ($request->hasFile('photo')) {
            $row['photo'] = $request->file('photo')->store('art-centres', 'public_uploads');
        }

        if ($existing) {
            DB::table('art_centres')->where('id', $existing->id)->update($row);
            if (isset($row['photo']) && $existing->photo) {
                Storage::disk('public_uploads')->delete($existing->photo);
            }
            $id = (int) $existing->id;
        } else {
            $id = (int) DB::table('art_centres')->insertGetId($row + [
                'zcc_id' => ZccScope::isZcc() ? ZccScope::zccId() : null,
                'created_by' => Auth::id(), 'created_at' => now(),
            ]);
        }

        return $this->success(['item' => $this->present($this->find($id))],
            $existing ? 'Centre updated successfully.' : 'Centre added successfully.', $existing ? 200 : 201);
    }

    /** Member state ids of the signed-in ZCC official's centre. */
    private function zccStates(): array
    {
        return ZccScope::coverage(ZccScope::zccId())['states'];
    }

    private function districtsOf(int $stateId): array
    {
        if (! $stateId) {
            return [];
        }

        return DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
            ->where('s.id', $stateId)->orderBy('d.DistrictName')
            ->get(['d.id', 'd.DistrictName as name'])->map(fn ($d) => ['id' => (int) $d->id, 'name' => $d->name])->all();
    }

    private function base()
    {
        return DB::table('art_centres as c')
            ->leftJoin('states as s', 's.id', '=', 'c.state_id')
            ->leftJoin('districts as d', 'd.id', '=', 'c.district_id')
            ->leftJoin('zonal_cultural_centres as z', 'z.id', '=', 'c.zcc_id')
            ->select(['c.*', 's.StateName as state_name', 'd.DistrictName as district_name', 'z.name as zcc_name', 'z.code as zcc_code']);
    }

    /** ZCC officials: only centres in the own ZCC's States / UTs. */
    private function scoped()
    {
        return $this->base()
            ->leftJoin('users as u', 'u.id', '=', 'c.created_by')
            ->addSelect('u.full_name as created_by_name')
            ->when(ZccScope::isZcc(), fn ($q) => $q->whereIn('c.state_id', $this->zccStates() ?: [-1]));
    }

    private function find(int $id): object
    {
        $c = $this->scoped()->where('c.id', $id)->first();
        abort_unless($c, 404, 'Centre not found.');

        return $c;
    }

    private function present(object $c): array
    {
        return [
            'id'             => (int) $c->id,
            'name'           => $c->name,
            'centre_type'    => $c->centre_type,
            'state_id'       => (int) $c->state_id,
            'state_name'     => $c->state_name,
            'district_id'    => $c->district_id ? (int) $c->district_id : null,
            'district_name'  => $c->district_name,
            'city'           => $c->city,
            'address'        => $c->address,
            'pincode'        => $c->pincode,
            'capacity'       => $c->capacity ? (int) $c->capacity : null,
            'facilities'     => $c->facilities,
            'description'    => $c->description,
            'contact_person' => $c->contact_person,
            'contact_mobile' => $c->contact_mobile,
            'contact_email'  => $c->contact_email,
            'map_url'        => $c->map_url,
            'photo_url'      => $this->uploadUrl($c->photo),
            'status'         => (int) $c->status,
            'added_by'       => $c->zcc_name ? "{$c->zcc_name} ({$c->zcc_code})" : 'Ministry of Culture',
            'created_by'     => $c->created_by_name ?? null,
        ];
    }

    private function presentPublic(object $c): array
    {
        $item = $this->present($c);
        unset($item['status'], $item['created_by']);

        return $item;
    }
}
