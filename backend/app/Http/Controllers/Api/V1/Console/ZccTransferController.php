<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Services\ZccTransferService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Artist Management -> Transfer of Profile (App\Services\ZccTransferService).
 *
 *   GET   /zcc-transfers?direction=incoming|outgoing&status=&search=&page=
 *                                       ZCC: requests to / from the own ZCC; Admin: all
 *   POST  /artists/{id}/zcc-transfer    { to_zcc_id, reason }   request a transfer
 *   POST  /zcc-transfers/{id}/accept    { remarks? }            receiving ZCC
 *   POST  /zcc-transfers/{id}/reject    { remarks }             receiving ZCC
 *   POST  /zcc-transfers/{id}/cancel                            requesting ZCC
 */
class ZccTransferController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly ZccTransferService $transfers) {}

    public function index(Request $request): JsonResponse
    {
        return $this->success($this->transfers->listing($request->user(), $request));
    }

    public function store(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'to_zcc_id' => ['required', 'integer'],
            'reason'    => ['required', 'string', 'min:5', 'max:1000'],
        ], ['reason.required' => 'Enter the reason for the transfer; the receiving organisation sees it.']);
        $this->transfers->request($request->user(), $id, (int) $data['to_zcc_id'], trim($data['reason']));

        return $this->success(null, 'Transfer request sent. The artist stays with your organisation until the receiving organisation accepts it.');
    }

    public function accept(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['nullable', 'string', 'max:1000']]);
        $this->transfers->accept($request->user(), $id, trim((string) ($data['remarks'] ?? '')) ?: null);

        return $this->success(null, 'Transfer accepted. The artist is now managed by your organisation.');
    }

    public function reject(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['required', 'string', 'max:1000']], ['remarks.required' => 'Enter the reason for rejecting the transfer.']);
        $this->transfers->reject($request->user(), $id, trim($data['remarks']));

        return $this->success(null, 'Transfer rejected. The artist stays with the current organisation.');
    }

    public function cancel(Request $request, int $id): JsonResponse
    {
        $this->transfers->cancel($request->user(), $id);

        return $this->success(null, 'Transfer request withdrawn.');
    }
}
