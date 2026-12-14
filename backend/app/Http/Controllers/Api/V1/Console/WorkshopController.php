<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Services\WorkshopService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Workshops for artists (console module /workshops, artist module /upcoming-workshops).
 * The logic is in App\Services\WorkshopService (shared with the mobile API).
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

    public function __construct(private readonly WorkshopService $workshops) {}

    public function index(): JsonResponse
    {
        return $this->success(['items' => $this->workshops->list()]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->workshops->item($id)]);
    }

    public function options(): JsonResponse
    {
        return $this->success($this->workshops->options());
    }

    public function districts(Request $request): JsonResponse
    {
        return $this->success(['districts' => $this->workshops->districtsOf((int) $request->query('state_id'))]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, $this->workshops->find($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->workshops->setStatus($id, (bool) $data['status']);

        return $this->success(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->workshops->delete($id);

        return $this->success(null, 'Workshop deleted successfully.');
    }

    /** Artists: active workshops that have not ended (or past ones with ?past=1), soonest first. */
    public function forArtist(Request $request): JsonResponse
    {
        return $this->success($this->workshops->forArtist($request));
    }

    /**
     * Public website (/workshop, no login): active workshops, upcoming and ongoing
     * first (soonest first), or past ones with ?type=past. 12 per page.
     */
    public function published(Request $request): JsonResponse
    {
        return $this->success($this->workshops->published($request));
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        [$item, $message, $status] = $this->workshops->save($request, $existing);

        return $this->success(['item' => $item], $message, $status);
    }
}
