<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Services\ArtCentreService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Art / Performance Centres (console module /art-centres, artist module /performance-centres).
 * The logic is in App\Services\ArtCentreService (shared with the mobile API).
 *
 * A ZCC official (role 8) adds and manages the centres in the member States / UTs
 * of the own ZCC (zcc_states, App\Support\ZccScope); the Ministry / Admin manage
 * every centre. Artists see the active centres, their own State first.
 *
 *   GET    /art-centres                   console list
 *   GET    /art-centres/options           centre types + States the user may choose
 *   GET    /art-centres/districts?state_id=
 *   POST   /art-centres                   create (multipart: photo)
 *   GET    /art-centres/{id}
 *   POST   /art-centres/{id}              update
 *   PATCH  /art-centres/{id}/status
 *   DELETE /art-centres/{id}
 *   GET    /artist/art-centres            active centres for artists (?state_id=&district_id=&type=&q=)
 */
class ArtCentreController extends Controller
{
    use ApiResponse, ConsoleScope;

    /** Kept for existing references; the list lives in ArtCentreService::TYPES. */
    public const TYPES = ArtCentreService::TYPES;

    public function __construct(private readonly ArtCentreService $centres) {}

    public function index(): JsonResponse
    {
        return $this->success(['items' => $this->centres->list()]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->centres->item($id)]);
    }

    public function options(): JsonResponse
    {
        return $this->success($this->centres->options());
    }

    public function districts(Request $request): JsonResponse
    {
        return $this->success(['districts' => $this->centres->districtsOf((int) $request->query('state_id'))]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, $this->centres->find($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        [$status, $message] = $this->centres->setStatus($id, (bool) $data['status']);

        return $this->success(['status' => $status], $message);
    }

    public function destroy(int $id): JsonResponse
    {
        $this->centres->delete($id);

        return $this->success(null, 'Centre deleted successfully.');
    }

    /** Artists: active centres, filtered; defaults to the artist's own State. */
    public function forArtist(Request $request): JsonResponse
    {
        return $this->success($this->centres->forArtist($request));
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        [$item, $message, $status] = $this->centres->save($request, $existing);

        return $this->success(['item' => $item], $message, $status);
    }
}
