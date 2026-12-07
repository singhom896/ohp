<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

/**
 * Website visitor counter for the Next.js footer (no login).
 *
 *   GET  /public/visitors        -> { total }
 *   POST /public/visitors/hit    -> { total }   counts one visit (today's row +1)
 *
 * The footer calls /hit once per browser session and GET otherwise.
 */
class VisitorController extends Controller
{
    use ApiResponse;

    public function show(): JsonResponse
    {
        return $this->success(['total' => $this->total()]);
    }

    public function hit(): JsonResponse
    {
        $now = now();
        DB::table('site_visits')->upsert(
            [['visited_on' => $now->toDateString(), 'hits' => 1, 'created_at' => $now, 'updated_at' => $now]],
            ['visited_on'],
            ['hits' => DB::raw('site_visits.hits + 1'), 'updated_at' => $now],
        );

        return $this->success(['total' => $this->total()]);
    }

    private function total(): int
    {
        return (int) DB::table('site_visits')->sum('hits');
    }
}
