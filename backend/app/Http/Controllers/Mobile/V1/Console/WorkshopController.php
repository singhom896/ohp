<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\WorkshopService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Workshops (module /workshops), same service and rules as the web console
 * (ZCC officials: workshops in the own ZCC's States / UTs).
 *
 *   GET    console/workshops                 { items, can_create, can_edit, can_delete }
 *   GET    console/workshops/options         { art_forms, states }
 *   GET    console/workshops/districts?state_id=
 *   GET    console/workshops/{id}            { item }
 *   POST   console/workshops                 multipart (WorkshopService::save fields; starts_at /
 *                                            ends_at as Y-m-d\TH:i, art_form_ids[], attachment)
 *   POST   console/workshops/{id}            update
 *   PATCH  console/workshops/{id}/status     { status: true|false }
 *   DELETE console/workshops/{id}
 */
class WorkshopController extends MobileController
{
    private const MODULE = '/workshops';

    public function __construct(private readonly WorkshopService $workshops) {}

    public function index(): JsonResponse
    {
        return $this->ok(['items' => $this->workshops->list()] + $this->rights());
    }

    public function options(): JsonResponse
    {
        return $this->ok($this->workshops->options());
    }

    public function districts(Request $request): JsonResponse
    {
        return $this->ok(['districts' => $this->workshops->districtsOf((int) $request->query('state_id'))]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->ok(['item' => $this->workshops->item($id)] + $this->rights());
    }

    public function store(Request $request): JsonResponse
    {
        [$item, $message, $status] = $this->workshops->save($request, null);

        return $this->ok(['item' => $item], $message, $status);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        [$item, $message, $status] = $this->workshops->save($request, $this->workshops->find($id));

        return $this->ok(['item' => $item], $message, $status);
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->workshops->setStatus($id, (bool) $data['status']);

        return $this->ok(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->workshops->delete($id);

        return $this->ok(null, 'Workshop deleted successfully.');
    }

    private function rights(): array
    {
        return [
            'can_create' => $this->can(self::MODULE, 'create'),
            'can_edit' => $this->can(self::MODULE, 'edit'),
            'can_delete' => $this->can(self::MODULE, 'delete'),
        ];
    }
}
