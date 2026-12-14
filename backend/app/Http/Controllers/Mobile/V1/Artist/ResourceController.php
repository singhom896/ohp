<?php

namespace App\Http\Controllers\Mobile\V1\Artist;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\ArtCentreService;
use App\Services\WorkshopService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Artist modules Upcoming Workshops (/upcoming-workshops) and Performance
 * Centres (/performance-centres): the same lists as the web portal.
 *
 *   GET artist/workshops?state_id=&art_form_id=&past=1
 *       { items, states, art_forms, own_state }
 *   GET artist/art-centres?state_id=&district_id=&type=&q=
 *       { items, states, districts, types, filters, own_state }
 *       (no state_id = the artist's own State; state_id= empty = all States)
 */
class ResourceController extends MobileController
{
    public function workshops(Request $request, WorkshopService $workshops): JsonResponse
    {
        return $this->ok($workshops->forArtist($request));
    }

    public function centres(Request $request, ArtCentreService $centres): JsonResponse
    {
        return $this->ok($centres->forArtist($request));
    }
}
