<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\AnnouncementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Announcements (module /announcements), same service and rules as the web
 * console (ZCC officials: own centre only, posted under the ZCC's name).
 *
 *   GET    console/announcements              { items, can_create, can_edit, can_delete }
 *   GET    console/announcements/{id}         { item }
 *   POST   console/announcements              multipart: title, body (HTML), link_url, attachment,
 *                                             publish_from, publish_to (Y-m-d), status 0|1
 *   POST   console/announcements/{id}         update (same fields)
 *   PATCH  console/announcements/{id}/status  { status: true|false }
 *   DELETE console/announcements/{id}
 */
class AnnouncementController extends MobileController
{
    private const MODULE = '/announcements';

    public function __construct(private readonly AnnouncementService $announcements) {}

    public function index(): JsonResponse
    {
        return $this->ok(['items' => $this->announcements->list()] + $this->rights());
    }

    public function show(int $id): JsonResponse
    {
        return $this->ok(['item' => $this->announcements->item($id)] + $this->rights());
    }

    public function store(Request $request): JsonResponse
    {
        [$item, $message, $status] = $this->announcements->save($request, null);

        return $this->ok(['item' => $item], $message, $status);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        [$item, $message, $status] = $this->announcements->save($request, $this->announcements->find($id));

        return $this->ok(['item' => $item], $message, $status);
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->announcements->setStatus($id, (bool) $data['status']);

        return $this->ok(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->announcements->delete($id);

        return $this->ok(null, 'Announcement deleted successfully.');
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
