<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\ArtCentreService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Art / Performance Centres (module /art-centres), same service and rules as the
 * web console (ZCC officials: centres in the own ZCC's States / UTs).
 *
 *   GET    console/art-centres                 { items, can_create, can_edit, can_delete }
 *   GET    console/art-centres/options         { types, states, zcc }
 *   GET    console/art-centres/districts?state_id=
 *   GET    console/art-centres/{id}            { item }
 *   POST   console/art-centres                 multipart (ArtCentreService::save fields, photo)
 *   POST   console/art-centres/{id}            update
 *   PATCH  console/art-centres/{id}/status     { status: true|false }
 *   DELETE console/art-centres/{id}
 */
class ArtCentreController extends MobileController
{
    private const MODULE = '/art-centres';

    public function __construct(private readonly ArtCentreService $centres) {}

    public function index(): JsonResponse
    {
        return $this->ok(['items' => $this->centres->list()] + $this->rights());
    }

    public function options(): JsonResponse
    {
        return $this->ok($this->centres->options());
    }

    public function districts(Request $request): JsonResponse
    {
        return $this->ok(['districts' => $this->centres->districtsOf((int) $request->query('state_id'))]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->ok(['item' => $this->centres->item($id)] + $this->rights());
    }

    public function store(Request $request): JsonResponse
    {
        [$item, $message, $status] = $this->centres->save($request, null);

        return $this->ok(['item' => $item], $message, $status);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        [$item, $message, $status] = $this->centres->save($request, $this->centres->find($id));

        return $this->ok(['item' => $item], $message, $status);
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->centres->setStatus($id, (bool) $data['status']);

        return $this->ok(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->centres->delete($id);

        return $this->ok(null, 'Centre deleted successfully.');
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
