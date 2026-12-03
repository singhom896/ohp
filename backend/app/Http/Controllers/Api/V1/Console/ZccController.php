<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Models\ZonalCulturalCentre;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Data Management -> Zonal Cultural Centres (module /zcc-master).
 *
 * The 7 ZCCs are fixed (seeded), so there is no create / delete: the
 * administrator maintains the contact details and the photo of the centre's
 * building. Each ZCC official sees the own building photo on the dashboard.
 *
 *   GET          /zcc-master
 *   GET          /zcc-master/{id}
 *   POST|PUT     /zcc-master/{id}          (multipart: building_photo)
 *   PATCH        /zcc-master/{id}/status
 */
class ZccController extends Controller
{
    use ApiResponse, ConsoleScope;

    public function index(): JsonResponse
    {
        $states = DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')
            ->orderBy('s.StateName')->get(['z.zcc_id', 's.StateName'])->groupBy('zcc_id');

        $items = ZonalCulturalCentre::query()->orderBy('position')->orderBy('id')->get()
            ->map(fn (ZonalCulturalCentre $z) => $this->present($z) + [
                'states' => ($states[$z->id] ?? collect())->pluck('StateName')->implode(', '),
            ]);

        return $this->success(['items' => $items]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->present(ZonalCulturalCentre::query()->findOrFail($id))]);
    }

    /** The 7 centres are fixed; there is no "add". */
    public function store(): JsonResponse
    {
        abort(405, 'The Zonal Cultural Centres are fixed. Edit an existing centre instead.');
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $zcc = ZonalCulturalCentre::query()->findOrFail($id);
        $data = $request->validate([
            'name'                => ['required', 'string', 'max:150'],
            'headquarters'        => ['required', 'string', 'max:100'],
            'contact_person'      => ['nullable', 'string', 'max:150'],
            'contact_designation' => ['nullable', 'string', 'max:150'],
            'contact_mobile'      => ['nullable', 'regex:/^[0-9+\-\s]{8,15}$/'],
            'contact_email'       => ['nullable', 'email', 'max:191'],
            'status'              => ['required', 'in:0,1'],
            'building_photo'      => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ], [
            'contact_mobile.regex' => 'Enter a valid phone number.',
            'building_photo.max'   => 'Please upload a photo smaller than or equal to 5 MB.',
        ]);

        $old = $zcc->building_photo;
        $zcc->fill(collect($data)->except('building_photo')->all());
        if ($request->hasFile('building_photo')) {
            $zcc->building_photo = $request->file('building_photo')->store('zcc', 'public_uploads');
        }
        $zcc->save();
        if ($old && $old !== $zcc->building_photo) {
            Storage::disk('public_uploads')->delete($old);
        }

        return $this->success(['item' => $this->present($zcc)], 'Zonal Cultural Centre updated successfully.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $zcc = ZonalCulturalCentre::query()->findOrFail($id);
        $zcc->update(['status' => (int) $data['status']]);

        return $this->success(['status' => (int) $zcc->status], $zcc->status ? 'Centre activated.' : 'Centre deactivated.');
    }

    private function present(ZonalCulturalCentre $z): array
    {
        return [
            'id'                  => $z->id,
            'code'                => $z->code,
            'name'                => $z->name,
            'headquarters'        => $z->headquarters,
            'contact_person'      => $z->contact_person,
            'contact_designation' => $z->contact_designation,
            'contact_mobile'      => $z->contact_mobile,
            'contact_email'       => $z->contact_email,
            'status'              => (int) $z->status,
            'building_photo_url'  => $this->uploadUrl($z->building_photo),
        ];
    }
}
