<?php

namespace App\Services;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

/**
 * DPDP activity log (table activity_logs, append-only). Never stores personal
 * data values: only who, when, what kind of action, which record, which field
 * names, IP. A failure to log never breaks the request.
 *
 *   ActivityLog::record('kyc_opened', 'Opened a KYC document', 'kyc', $ownerId, ['path' => ...]);
 */
class ActivityLog
{
    public static function record(string $event, string $description, ?string $area = null, ?int $subjectId = null, array $properties = [], ?Request $request = null, ?int $actorId = null, ?int $actorRole = null): void
    {
        try {
            $request ??= request();
            $actor = $actorId === null ? auth('api')->user() : null;
            if ($actorId !== null && $actorRole === null) {
                $actorRole = (int) DB::table('users')->where('id', $actorId)->value('role_id') ?: null;
            }

            DB::table('activity_logs')->insert([
                'user_id' => $actorId ?? $actor?->id,
                'role' => $actorRole ?? ($actor ? (int) $actor->role_id : null),
                'event' => mb_substr($event, 0, 20),
                'area' => $area ? mb_substr($area, 0, 60) : null,
                'subject_id' => $subjectId,
                'description' => mb_substr($description, 0, 255),
                'properties' => $properties ? json_encode($properties) : null,
                'method' => $request?->method(),
                'route' => $request ? mb_substr('/'.ltrim((string) ($request->route()?->uri() ?? $request->path()), '/'), 0, 191) : null,
                'ip_address' => $request?->ip(),
                'user_agent' => $request ? mb_substr((string) $request->userAgent(), 0, 500) : null,
                'created_at' => now(),
            ]);
        } catch (\Throwable $e) {
            Log::warning('Activity log failed: '.$e->getMessage());
        }
    }
}
