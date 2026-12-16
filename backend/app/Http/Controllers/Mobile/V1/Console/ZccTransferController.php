<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Services\ZccTransferService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Transfer of Profile (module /zcc-transfers), same service as the web.
 *
 *   GET  console/zcc-transfers?direction=incoming|outgoing&status=pending|accepted|rejected|cancelled|all&search=&page=
 *   POST console/zcc-transfers/{id}/accept   { remarks? }
 *   POST console/zcc-transfers/{id}/reject   { remarks }
 *   POST console/zcc-transfers/{id}/cancel
 *   (request: POST console/artists/{id}/zcc-transfer)
 */
class ZccTransferController extends MobileController
{
    public function __construct(private readonly ZccTransferService $transfers) {}

    public function index(Request $request): JsonResponse
    {
        return $this->ok($this->transfers->listing($request->user(), $request) + [
            'can_edit' => $this->can('/zcc-transfers', 'edit'),
            'can_create' => $this->can('/zcc-transfers', 'create'),
        ]);
    }

    public function accept(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['nullable', 'string', 'max:1000']]);
        $this->transfers->accept($request->user(), $id, trim((string) ($data['remarks'] ?? '')) ?: null);

        return $this->ok(null, 'Transfer accepted. The artist is now managed by your organisation.');
    }

    public function reject(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['required', 'string', 'max:1000']], ['remarks.required' => 'Enter the reason for rejecting the transfer.']);
        $this->transfers->reject($request->user(), $id, trim($data['remarks']));

        return $this->ok(null, 'Transfer rejected. The artist stays with the current organisation.');
    }

    public function cancel(Request $request, int $id): JsonResponse
    {
        $this->transfers->cancel($request->user(), $id);

        return $this->ok(null, 'Transfer request withdrawn.');
    }
}
