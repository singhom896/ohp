<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use App\Support\AwardCategories;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Data Management masters: art forms, awards, group types, institution
 * types, languages, regions. Each has its own module (page_url /{resource})
 * and the route checks that module's permission. ZCC officials work on the
 * masters of their own country (same scope as the web).
 *
 *   GET   console/masters                     available resources + rights
 *   GET   console/masters/{resource}           ?search=
 *   POST  console/masters/{resource}           create
 *   POST  console/masters/{resource}/{id}      update
 *   PATCH console/masters/{resource}/{id}/status
 */
class MasterController extends MobileController
{
    use ConsoleAccess;

    /** resource => [table, label, fields: name => [rules, label, type, options?]]. A "sometimes" field left out of a request keeps its value. */
    public const RESOURCES = [
        'art-forms' => ['art_forms', 'Art Forms', [
            'parent_id' => [['required', 'integer', 'min:0'], 'Category (0 = main art form)', 'parent'],
            'name' => [['required', 'string', 'max:150'], 'Name', 'text'],
            'description' => [['nullable', 'string', 'max:2000'], 'Description', 'textarea'],
        ]],
        'artist-awards' => ['art_award_masters', 'Artist Awards', [
            'category' => [['sometimes', 'required', 'in:'.AwardCategories::CSV], 'Category', 'select', AwardCategories::ALL],
            'name' => [['required', 'string', 'max:255'], 'Award name', 'text'],
            'description' => [['nullable', 'string', 'max:500'], 'Description', 'textarea'],
        ]],
        'artist-groups' => ['art_group_types', 'Artist Group Types', [
            'name' => [['required', 'string', 'max:150'], 'Group type', 'text'],
            'description' => [['nullable', 'string', 'max:255'], 'Description', 'textarea'],
        ]],
        'artist-institution' => ['art_institution_types', 'Institution Types', [
            'name' => [['required', 'string', 'max:150'], 'Institution type', 'text'],
            'description' => [['nullable', 'string', 'max:255'], 'Description', 'textarea'],
        ]],
        'artist-languages' => ['art_languages', 'Artist Languages', [
            'name' => [['required', 'string', 'max:100'], 'Language', 'text'],
            'iso_code' => [['required', 'string', 'max:10'], 'ISO code', 'text'],
        ]],
        'regions' => ['art_regions', 'Regions', [
            'name' => [['required', 'string', 'max:150'], 'Region / State', 'text'],
            'short_name' => [['nullable', 'string', 'max:150'], 'Short name', 'text'],
            'region_type' => [['nullable', 'string', 'max:50'], 'Region type', 'text'],
        ]],
    ];

    public function resources(): JsonResponse
    {
        return $this->ok(collect(self::RESOURCES)->map(fn ($cfg, $key) => [
            'key' => $key,
            'label' => $cfg[1],
            'view' => $this->can('/'.$key, 'view'),
            'create' => $this->can('/'.$key, 'create'),
            'edit' => $this->can('/'.$key, 'edit'),
        ])->filter(fn ($r) => $r['view'])->values());
    }

    // Route values are read by name: Laravel passes the `resource` default after {id}.
    public function index(Request $request): JsonResponse
    {
        $resource = (string) $request->route('resource');
        [$table, $label, $fields] = $this->config($resource);
        $search = trim((string) $request->query('search', ''));
        $q = $this->scoped($table, 'x')
            ->when($search !== '', fn ($w) => $w->where('x.name', 'ilike', "%{$search}%"));
        if ($resource === 'art-forms') {
            $q->leftJoin('art_forms as p', 'p.id', '=', 'x.parent_id')->addSelect('p.name as parent_name')
                ->orderByRaw('CASE WHEN x.parent_id = 0 THEN x.id ELSE x.parent_id END')->orderBy('x.parent_id')->orderBy('x.name');
        } elseif ($resource === 'artist-languages') {
            $q->orderBy('x.sort_order')->orderBy('x.name');
        } else {
            $q->orderBy('x.name');
        }
        $items = $q->addSelect('x.*')->limit(1000)->get();

        return $this->ok([
            'label' => $label,
            'fields' => collect($fields)->map(fn ($f, $name) => ['name' => $name, 'label' => $f[1], 'type' => $f[2], 'required' => in_array('required', $f[0], true)] + (isset($f[3]) ? ['options' => $f[3]] : []))->values(),
            'items' => $items->map(fn ($r) => ['id' => (int) $r->id, 'status' => (int) $r->status, 'parent_name' => $r->parent_name ?? null]
                + collect($fields)->keys()->mapWithKeys(fn ($k) => [$k => $r->{$k} ?? null])->all())->values(),
            'parents' => $resource === 'art-forms'
                ? $this->scoped('art_forms', 'x')->where('x.parent_id', 0)->orderBy('x.name')->get(['x.id', 'x.name']) : [],
            'can_create' => $this->can('/'.$resource, 'create'),
            'can_edit' => $this->can('/'.$resource, 'edit'),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, (string) $request->route('resource'), null);
    }

    public function update(Request $request): JsonResponse
    {
        return $this->save($request, (string) $request->route('resource'), (int) $request->route('id'));
    }

    public function status(Request $request): JsonResponse
    {
        $resource = (string) $request->route('resource');
        $id = (int) $request->route('id');
        [$table, $label] = $this->config($resource);
        $data = $request->validate(['status' => ['required', 'in:0,1']]);
        $q = $this->scoped($table, 'x')->where('x.id', $id);
        abort_unless($q->exists(), 404, "{$label} record not found.");
        DB::table($table)->where('id', $id)->update(['status' => (int) $data['status'], 'updated_at' => now()]);

        return $this->ok(['status' => (int) $data['status']], (int) $data['status'] ? 'Activated.' : 'Deactivated.');
    }

    private function save(Request $request, string $resource, ?int $id): JsonResponse
    {
        [$table, $label, $fields] = $this->config($resource);
        if ($id) {
            abort_unless($this->scoped($table, 'x')->where('x.id', $id)->exists(), 404, "{$label} record not found.");
        }
        $country = $this->country();
        $data = $request->validate(collect($fields)->map(fn ($f) => $f[0])->all() + ['status' => ['required', 'in:0,1']]);

        $values = ['country_id' => $country, 'status' => (int) $data['status'], 'updated_at' => now()];
        foreach ($fields as $field => [$rules]) {
            if (! array_key_exists($field, $data) && in_array('sometimes', $rules, true)) {
                continue;
            }
            $v = $data[$field] ?? null;
            $values[$field] = is_string($v) ? trim($v) : $v;
        }

        if ($resource === 'art-forms' && (int) $values['parent_id'] > 0) {
            $ok = DB::table('art_forms')->where('id', (int) $values['parent_id'])->where('parent_id', 0)->where('country_id', $country)->exists();
            abort_unless($ok, 422, 'Please select a valid parent art form for the sub art form.');
            abort_if($id && $id === (int) $values['parent_id'], 422, 'An art form cannot be its own parent.');
            abort_if($id && DB::table('art_forms')->where('parent_id', $id)->exists(), 422,
                'This art form has sub art forms and cannot be moved under another art form.');
        }

        if ($id) {
            DB::table($table)->where('id', $id)->update($values);
        } else {
            $id = DB::table($table)->insertGetId($values + ['created_at' => now()]);
        }

        return $this->ok(['id' => $id], $label.' saved successfully.', $request->route('id') ? 200 : 201);
    }

    /** Masters belong to a country: a ZCC official uses its own, others India (the portal country). */
    private function country(): int
    {
        return $this->isZcc() ? $this->scopedCountry() : 104;
    }

    private function scoped(string $table, string $alias)
    {
        return DB::table("{$table} as {$alias}")->when($this->isZcc(), fn ($q) => $q->where("{$alias}.country_id", $this->scopedCountry()));
    }

    private function config(string $resource): array
    {
        abort_unless(isset(self::RESOURCES[$resource]), 404, 'Unknown master.');

        return self::RESOURCES[$resource];
    }
}
