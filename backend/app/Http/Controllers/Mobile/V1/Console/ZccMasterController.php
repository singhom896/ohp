<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\ZccMasterService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Data Management -> Zonal Cultural Centres (module /zcc-master), same service
 * as the web. The 7 ZCCs are fixed: no create / delete.
 *
 *   GET   console/zcc-master               { items, can_edit }
 *   GET   console/zcc-master/{id}          { item }
 *   POST  console/zcc-master/{id}          multipart: name, headquarters, contact_person,
 *                                          contact_designation, contact_mobile, contact_email,
 *                                          status 0|1, building_photo
 *   PATCH console/zcc-master/{id}/status   { status: true|false }
 */
class ZccMasterController extends MobileController
{
    public function __construct(private readonly ZccMasterService $zccs) {}

    public function index(): JsonResponse
    {
        return $this->ok(['items' => $this->zccs->list(), 'can_edit' => $this->can('/zcc-master', 'edit')]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->ok(['item' => $this->zccs->item($id), 'can_edit' => $this->can('/zcc-master', 'edit')]);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->ok(['item' => $this->zccs->update($request, $id)], 'Zonal Cultural Centre updated successfully.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->zccs->setStatus($id, (bool) $data['status']);

        return $this->ok(['status' => $status], $message);
    }
}
