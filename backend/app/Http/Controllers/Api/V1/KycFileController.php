<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\KycStorage;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

/**
 * DPDP: opens a private KYC document from a signed, short-lived link made by
 * App\Support\KycStorage::url(). The link is bound to the user it was issued
 * to; access is checked again here (the user may have been deactivated or
 * lost the role since) and every opening is written to the log.
 *
 *   GET /api/v1/kyc/file?path=kyc/...&viewer=ID&expires=...&signature=...
 */
class KycFileController extends Controller
{
    public function show(Request $request): StreamedResponse
    {
        $path = (string) $request->query('path');
        abort_unless(KycStorage::isKyc($path) && ! str_contains($path, '..'), 404);

        $viewer = User::query()->where('id', (int) $request->query('viewer'))->where('active', 1)->first();
        abort_unless($viewer && KycStorage::canView($viewer, $path), 403, 'You are not allowed to open this document.');

        $disk = Storage::disk(KycStorage::DISK);
        abort_unless($disk->exists($path), 404);

        $ownerId = KycStorage::ownerOf($path);
        Log::info('DPDP KYC document opened', [
            'path' => $path, 'viewer_id' => $viewer->id, 'viewer_role' => (int) $viewer->role_id,
            'owner_id' => $ownerId, 'ip' => $request->ip(),
        ]);
        \App\Services\ActivityLog::record('kyc_opened', 'Opened the KYC document of account #'.($ownerId ?? '?'), 'kyc-documents', $ownerId,
            ['document' => basename($path), 'own' => $ownerId === (int) $viewer->id], $request, (int) $viewer->id, (int) $viewer->role_id);

        return $disk->response($path, basename($path), [
            'Cache-Control' => 'private, no-store, max-age=0',
            'X-Content-Type-Options' => 'nosniff',
            'Referrer-Policy' => 'no-referrer',
        ], 'inline');
    }
}
