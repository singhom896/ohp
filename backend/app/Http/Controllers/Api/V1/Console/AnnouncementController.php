<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Services\AnnouncementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Announcements (module /announcements), shown on the home page.
 * The logic is in App\Services\AnnouncementService (shared with the mobile API).
 *
 * Decentralised: the Ministry / Admin and every Zonal Cultural Centre post their
 * own announcements. A ZCC official (role 8) sees and manages only the
 * announcements of the own centre; they are published under the ZCC's name.
 *
 *   GET    /announcements                 console list
 *   POST   /announcements                 create (multipart: attachment)
 *   GET    /announcements/{id}
 *   POST   /announcements/{id}            update
 *   PATCH  /announcements/{id}/status
 *   DELETE /announcements/{id}
 *   GET    /public/announcements          published, for the home page
 */
class AnnouncementController extends Controller
{
    use ApiResponse, ConsoleScope;

    public function __construct(private readonly AnnouncementService $announcements) {}

    public function index(): JsonResponse
    {
        return $this->success(['items' => $this->announcements->list()]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->announcements->item($id)]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, $this->announcements->find($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->announcements->setStatus($id, (bool) $data['status']);

        return $this->success(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->announcements->delete($id);

        return $this->success(null, 'Announcement deleted successfully.');
    }

    /** Published announcements, newest first: 12 for the home page ticker, ?all=1 for the Announcements page. */
    public function published(Request $request): JsonResponse
    {
        return $this->success(['items' => $this->announcements->published($request->boolean('all'))]);
    }

    /** GET /public/announcements/{id}: one published announcement (detail page). */
    public function publishedOne(int $id): JsonResponse
    {
        return $this->success(['item' => $this->announcements->publishedOne($id)]);
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        [$item, $message, $status] = $this->announcements->save($request, $existing);

        return $this->success(['item' => $item], $message, $status);
    }
}
