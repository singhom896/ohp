<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

/**
 * Workshops for artists (console module /workshops, artist module /upcoming-workshops).
 *
 * A ZCC official (role 8) adds workshops in the member States / UTs of the own ZCC,
 * with venue, start / end date and time and the art forms covered; the Ministry /
 * Admin manage every workshop. Artists see the upcoming active workshops.
 *
 *   GET    /workshops                     console list
 *   GET    /workshops/options             art forms + States the user may choose
 *   GET    /workshops/districts?state_id=
 *   POST   /workshops                     create (multipart: attachment)
 *   GET    /workshops/{id}
 *   POST   /workshops/{id}                update
 *   PATCH  /workshops/{id}/status
 *   DELETE /workshops/{id}
 *   GET    /artist/workshops              upcoming workshops (?state_id=&art_form_id=&past=1)
 */
class WorkshopController extends Controller
{
    use ApiResponse, ConsoleScope;

    private const INDIA = 104;

    public function index(): JsonResponse
    {
        $forms = $this->artFormNames();
        $items = $this->scoped()->orderByDesc('w.starts_at')->get()->map(fn ($w) => $this->present($w, $forms));

        return $this->success(['items' => $items]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->present($this->find($id), $this->artFormNames())]);
    }

    public function options(): JsonResponse
    {
        $states = DB::table('states')
            ->when(ZccScope::isZcc(), fn ($q) => $q->whereIn('id', $this->zccStates() ?: [-1]))
            ->orderBy('StateName')->get(['id', 'StateName as name']);

        return $this->success(['art_forms' => $this->artFormOptions(), 'states' => $states]);
    }

    public function districts(Request $request): JsonResponse
    {
        return $this->success(['districts' => $this->districtsOf((int) $request->query('state_id'))]);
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
        DB::table('workshops')->where('id', $id)->update(['status' => (int) $data['status'], 'updated_by' => Auth::id(), 'updated_at' => now()]);

        return $this->success(['status' => (int) $data['status']], $data['status'] ? 'Workshop is now visible to artists.' : 'Workshop hidden from artists.');
    }

    public function destroy(int $id): JsonResponse
    {
        $w = $this->find($id);
        DB::table('workshops')->where('id', $id)->delete();
        if ($w->attachment) {
            Storage::disk('public_uploads')->delete($w->attachment);
        }

        return $this->success(null, 'Workshop deleted successfully.');
    }

    /** Artists: active workshops that have not ended (or past ones with ?past=1), soonest first. */
    public function forArtist(Request $request): JsonResponse
    {
        $own = (int) (Auth::user()?->state ?? 0) ?: null;
        $stateId = $request->has('state_id') ? ((int) $request->query('state_id') ?: null) : null;
        $artFormId = (int) $request->query('art_form_id') ?: null;
        $past = $request->boolean('past');
        $forms = $this->artFormNames();

        $items = $this->base()->where('w.status', 1)
            ->when($past, fn ($q) => $q->where('w.ends_at', '<', now()), fn ($q) => $q->where('w.ends_at', '>=', now()))
            ->when($stateId, fn ($q) => $q->where('w.state_id', $stateId))
            ->when($artFormId, fn ($q) => $q->whereRaw("(',' || w.art_form_ids || ',') LIKE ?", ['%,'.$artFormId.',%']))
            ->orderBy('w.starts_at', $past ? 'desc' : 'asc')->limit(200)->get()
            ->map(fn ($w) => $this->present($w, $forms) + ['in_own_state' => $own && (int) $w->state_id === $own])
            // The artist's own State first, then by date (already sorted).
            ->sortBy(fn ($w) => $w['in_own_state'] ? 0 : 1)->values()
            ->map(function ($w) {
                unset($w['status'], $w['created_by']);

                return $w;
            });

        $states = DB::table('workshops as w')->join('states as s', 's.id', '=', 'w.state_id')
            ->where('w.status', 1)->where('w.ends_at', '>=', now())
            ->groupBy('s.id', 's.StateName')->orderBy('s.StateName')
            ->get(['s.id', 's.StateName as name', DB::raw('COUNT(*) as total')]);

        return $this->success([
            'items'     => $items,
            'states'    => $states,
            'art_forms' => $this->artFormOptions(),
            'own_state' => $own,
        ]);
    }

    /**
     * Public website (/workshop, no login): active workshops, upcoming and ongoing
     * first (soonest first), or past ones with ?type=past. 12 per page.
     */
    public function published(Request $request): JsonResponse
    {
        $data = $request->validate([
            'search'   => ['nullable', 'string', 'max:100'],
            'art_form'     => ['nullable', 'integer'],
            'sub_art_form' => ['nullable', 'integer'],
            'state_id'     => ['nullable', 'integer'],
            'type'         => ['nullable', 'in:upcoming,past'],
            'page'     => ['nullable', 'integer', 'min:1'],
        ]);
        $past = ($data['type'] ?? null) === 'past';
        $forms = $this->artFormNames();
        $all = DB::table('art_forms')->where('country_id', self::INDIA)->where('status', 1)
            ->orderBy('sort_order')->orderBy('name')->get(['id', 'parent_id', 'name']);
        // A sub art form matches itself; an art form matches itself and all its sub art forms.
        $subId = (int) ($data['sub_art_form'] ?? 0);
        $formId = (int) ($data['art_form'] ?? 0);
        $match = $subId ? [$subId]
            : ($formId ? array_merge([$formId], $all->where('parent_id', $formId)->pluck('id')->map(fn ($v) => (int) $v)->all()) : []);

        $page = $this->base()->where('w.status', 1)
            ->when($past, fn ($q) => $q->where('w.ends_at', '<', now()), fn ($q) => $q->where('w.ends_at', '>=', now()))
            ->when($data['state_id'] ?? null, fn ($q, $v) => $q->where('w.state_id', (int) $v))
            ->when($match, fn ($q) => $q->where(function ($w) use ($match) {
                foreach ($match as $id) {
                    $w->orWhereRaw("(',' || w.art_form_ids || ',') LIKE ?", ['%,'.$id.',%']);
                }
            }))
            ->when($data['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('w.title', 'ilike', "%{$s}%")->orWhere('w.venue', 'ilike', "%{$s}%")))
            ->orderBy('w.starts_at', $past ? 'desc' : 'asc')->orderBy('w.id')
            ->paginate(12, ['*'], 'page', (int) ($data['page'] ?? 1));

        $items = collect($page->items())->map(function ($w) use ($forms) {
            $item = $this->present($w, $forms);
            unset($item['status'], $item['created_by'], $item['art_form_ids'], $item['starts_at'], $item['ends_at']);

            return $item;
        })->values();

        $states = DB::table('workshops as w')->join('states as s', 's.id', '=', 'w.state_id')
            ->where('w.status', 1)
            ->groupBy('s.id', 's.StateName')->orderBy('s.StateName')
            ->get(['s.id', 's.StateName as name']);

        return $this->success([
            'items'     => $items,
            'meta'      => [
                'current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'per_page' => $page->perPage(),
                'total' => $page->total(), 'from' => $page->firstItem(), 'to' => $page->lastItem(),
            ],
            'states'    => $states,
            'art_forms'     => $all->where('parent_id', 0)->map(fn ($a) => ['id' => (int) $a->id, 'name' => $a->name])->values(),
            'sub_art_forms' => $all->where('parent_id', '!=', 0)->map(fn ($a) => ['id' => (int) $a->id, 'name' => $a->name, 'parent_id' => (int) $a->parent_id])->values(),
        ]);
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        $data = $request->validate([
            'title'          => ['required', 'string', 'max:255'],
            'description'    => ['nullable', 'string', 'max:5000'],
            'art_form_ids'   => ['required', 'array', 'min:1', 'max:40'],
            'art_form_ids.*' => ['integer', 'distinct'],
            'state_id'       => ['required', 'integer', 'exists:states,id'],
            'district_id'    => ['nullable', 'integer'],
            'venue'          => ['required', 'string', 'max:500'],
            'map_url'        => ['nullable', 'url:http,https', 'max:2048'],
            // datetime-local values, e.g. 2026-12-07T10:00
            'starts_at'      => ['required', 'date_format:Y-m-d\TH:i'],
            'ends_at'        => ['required', 'date_format:Y-m-d\TH:i'],
            'seats'          => ['nullable', 'integer', 'min:1', 'max:100000'],
            'contact_person' => ['nullable', 'string', 'max:150'],
            'contact_mobile' => ['nullable', 'regex:/^[6-9]\d{9}$/'],
            'contact_email'  => ['nullable', 'email', 'max:191'],
            'attachment'     => ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
            'status'         => ['required', 'in:0,1'],
        ], [
            'title.required'        => 'Enter the title of the workshop.',
            'art_form_ids.required' => 'Select at least one art form.',
            'state_id.required'     => 'Select the State / UT.',
            'venue.required'        => 'Enter the venue / location of the workshop.',
            'starts_at.required'    => 'Select the start date and time.',
            'ends_at.required'      => 'Select the end date and time.',
            'starts_at.date_format' => 'Select a valid start date and time.',
            'ends_at.date_format'   => 'Select a valid end date and time.',
            'contact_mobile.regex'  => 'Enter a valid 10-digit mobile number.',
            'map_url.url'           => 'Enter a full link starting with https://',
            'attachment.max'        => 'Please upload a file smaller than or equal to 5 MB.',
        ]);

        $start = Carbon::createFromFormat('Y-m-d\TH:i', $data['starts_at']);
        $end = Carbon::createFromFormat('Y-m-d\TH:i', $data['ends_at']);
        // A new workshop cannot start in the past (an existing one may be edited after it started).
        if (! $existing && $start->isPast()) {
            throw ValidationException::withMessages(['starts_at' => 'Choose a start date and time in the future.']);
        }
        if ($end->lte($start)) {
            throw ValidationException::withMessages(['ends_at' => 'The workshop must end after it starts.']);
        }

        $stateId = (int) $data['state_id'];
        if (ZccScope::isZcc()) {
            abort_unless(in_array($stateId, $this->zccStates(), true), 422, 'You can add workshops only in the States / UTs of your Zonal Cultural Centre.');
        }
        $districtId = ! empty($data['district_id']) ? (int) $data['district_id'] : null;
        if ($districtId) {
            abort_unless(collect($this->districtsOf($stateId))->contains('id', $districtId), 422, 'The district does not belong to the selected State / UT.');
        }
        $validForms = collect($this->artFormOptions())->pluck('value')->all();
        $forms = array_values(array_unique(array_map('intval', $data['art_form_ids'])));
        abort_if(array_diff($forms, $validForms), 422, 'Select art forms from the list.');
        sort($forms);

        $row = [
            'title'          => trim($data['title']),
            'description'    => $data['description'] ?? null,
            'art_form_ids'   => implode(',', $forms),
            'state_id'       => $stateId,
            'district_id'    => $districtId,
            'venue'          => trim($data['venue']),
            'map_url'        => $data['map_url'] ?? null,
            'starts_at'      => $start,
            'ends_at'        => $end,
            'seats'          => $data['seats'] ?? null,
            'contact_person' => $data['contact_person'] ?? null,
            'contact_mobile' => $data['contact_mobile'] ?? null,
            'contact_email'  => $data['contact_email'] ?? null,
            'status'         => (int) $data['status'],
            'updated_by'     => Auth::id(),
            'updated_at'     => now(),
        ];
        if ($request->hasFile('attachment')) {
            $row['attachment'] = $request->file('attachment')->store('workshops', 'public_uploads');
        }

        if ($existing) {
            DB::table('workshops')->where('id', $existing->id)->update($row);
            if (isset($row['attachment']) && $existing->attachment) {
                Storage::disk('public_uploads')->delete($existing->attachment);
            }
            $id = (int) $existing->id;
        } else {
            $id = (int) DB::table('workshops')->insertGetId($row + [
                'zcc_id' => ZccScope::isZcc() ? ZccScope::zccId() : null,
                'created_by' => Auth::id(), 'created_at' => now(),
            ]);
        }

        return $this->success(['item' => $this->present($this->find($id), $this->artFormNames())],
            $existing ? 'Workshop updated successfully.' : 'Workshop added successfully.', $existing ? 200 : 201);
    }

    /** Active art forms: categories and their specific forms ("Category › Form"). */
    private function artFormOptions(): array
    {
        $all = DB::table('art_forms')->where('country_id', self::INDIA)->where('status', 1)
            ->orderBy('sort_order')->orderBy('name')->get(['id', 'parent_id', 'name']);
        $out = [];
        foreach ($all->where('parent_id', 0) as $cat) {
            $out[] = ['value' => (int) $cat->id, 'label' => $cat->name];
            foreach ($all->where('parent_id', $cat->id) as $sub) {
                $out[] = ['value' => (int) $sub->id, 'label' => "{$cat->name} › {$sub->name}"];
            }
        }

        return $out;
    }

    /** @return array<int, string> art_forms.id => name */
    private function artFormNames(): array
    {
        return DB::table('art_forms')->pluck('name', 'id')->all();
    }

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
        return DB::table('workshops as w')
            ->leftJoin('states as s', 's.id', '=', 'w.state_id')
            ->leftJoin('districts as d', 'd.id', '=', 'w.district_id')
            ->leftJoin('zonal_cultural_centres as z', 'z.id', '=', 'w.zcc_id')
            ->select(['w.*', 's.StateName as state_name', 'd.DistrictName as district_name', 'z.name as zcc_name', 'z.code as zcc_code']);
    }

    /** ZCC officials: only workshops in the own ZCC's States / UTs. */
    private function scoped()
    {
        return $this->base()
            ->leftJoin('users as u', 'u.id', '=', 'w.created_by')
            ->addSelect('u.full_name as created_by_name')
            ->when(ZccScope::isZcc(), fn ($q) => $q->whereIn('w.state_id', $this->zccStates() ?: [-1]));
    }

    private function find(int $id): object
    {
        $w = $this->scoped()->where('w.id', $id)->first();
        abort_unless($w, 404, 'Workshop not found.');

        return $w;
    }

    private function present(object $w, array $forms): array
    {
        $start = Carbon::parse($w->starts_at);
        $end = Carbon::parse($w->ends_at);
        $ids = array_values(array_filter(array_map('intval', explode(',', (string) $w->art_form_ids))));

        return [
            'id'             => (int) $w->id,
            'title'          => $w->title,
            'description'    => $w->description,
            'art_form_ids'   => array_map('strval', $ids),
            'art_forms'      => array_values(array_filter(array_map(fn ($id) => $forms[$id] ?? null, $ids))),
            'state_id'       => (int) $w->state_id,
            'state_name'     => $w->state_name,
            'district_id'    => $w->district_id ? (int) $w->district_id : null,
            'district_name'  => $w->district_name,
            'venue'          => $w->venue,
            'map_url'        => $w->map_url,
            // datetime-local values for the edit form.
            'starts_at'      => $start->format('Y-m-d\TH:i'),
            'ends_at'        => $end->format('Y-m-d\TH:i'),
            'when'           => $start->isSameDay($end)
                ? $start->format('d M Y, h:i A').' – '.$end->format('h:i A')
                : $start->format('d M Y, h:i A').' – '.$end->format('d M Y, h:i A'),
            'state'          => $end->isPast() ? 'completed' : ($start->isPast() ? 'ongoing' : 'upcoming'),
            'seats'          => $w->seats ? (int) $w->seats : null,
            'contact_person' => $w->contact_person,
            'contact_mobile' => $w->contact_mobile,
            'contact_email'  => $w->contact_email,
            'attachment_url' => $this->uploadUrl($w->attachment),
            'status'         => (int) $w->status,
            'added_by'       => $w->zcc_name ? "{$w->zcc_name} ({$w->zcc_code})" : 'Ministry of Culture',
            'created_by'     => $w->created_by_name ?? null,
        ];
    }
}
