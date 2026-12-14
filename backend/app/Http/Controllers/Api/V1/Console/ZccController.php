<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Services\ZccMasterService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Data Management -> Zonal Cultural Centres (module /zcc-master).
 * The logic is in App\Services\ZccMasterService (shared with the mobile API).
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

    public function __construct(private readonly ZccMasterService $zccs) {}

    public function index(): JsonResponse
    {
        return $this->success(['items' => $this->zccs->list()]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->zccs->item($id)]);
    }

    /** The 7 centres are fixed; there is no "add". */
    public function store(): JsonResponse
    {
        abort(405, 'The Zonal Cultural Centres are fixed. Edit an existing centre instead.');
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->success(['item' => $this->zccs->update($request, $id)], 'Zonal Cultural Centre updated successfully.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->zccs->setStatus($id, (bool) $data['status']);

        return $this->success(['status' => $status], $message);
    }
}
