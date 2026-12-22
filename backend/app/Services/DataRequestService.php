<?php

namespace App\Services;

use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * DPDP correction / erasure requests (table data_requests), made from Privacy &
 * Data Settings (signed in) or the public /delete-account page. They go to the
 * Admins and, for artists, the Nodal Officers of their Zonal Cultural Centre(s),
 * who act on them in Data Requests.
 */
class DataRequestService
{
    public function __construct(private readonly NotificationService $notifications) {}

    /** Whether the user already has a pending / in-progress request of this type. */
    public function hasOpen(int $userId, string $type): bool
    {
        return DB::table('data_requests')->where('user_id', $userId)->where('type', $type)
            ->whereIn('status', ['pending', 'in_progress'])->exists();
    }

    /** Records the request, tells the officers and the user. Returns the request id. */
    public function create(User $user, string $type, ?array $fields, ?string $details, Request $request): int
    {
        $id = DB::table('data_requests')->insertGetId([
            'user_id' => $user->id, 'role' => (int) $user->role_id, 'type' => $type,
            'fields' => $fields ? json_encode($fields) : null, 'details' => $details, 'status' => 'pending',
            'ip_address' => $request->ip(), 'user_agent' => mb_substr((string) $request->userAgent(), 0, 500),
            'created_at' => now(), 'updated_at' => now(),
        ]);

        $label = $type === 'erasure' ? 'account deletion / erasure' : 'data correction';
        $this->notifications->notify($this->handlers($user), 'DPDP '.$label.' request #'.$id,
            sprintf('%s (%s) has requested %s. Please process it within the statutory time limit.', $user->full_name ?: 'A user', $user->regno ?: 'ID '.$user->id, $label), '/data-requests?id='.$id);
        $this->notifications->notify($user->id, 'Your '.$label.' request was received',
            'Request #'.$id.' has been sent to the officer responsible for your account. You will be informed of the outcome.', '/privacy-settings');

        return $id;
    }

    /** Admins, plus the Nodal Officers of the artist's ZCC(s). */
    private function handlers(User $user): array
    {
        $ids = User::query()->whereIn('role_id', [1, 2])->where('active', 1)->pluck('id');
        if (isset(ArtistProfileService::TYPES[(int) $user->role_id])) {
            $ids = $ids->merge(ZccScope::officialsFor($user)->pluck('id'));
        }

        return $ids->map(fn ($id) => (int) $id)->unique()->reject(fn ($id) => $id === (int) $user->id)->values()->all();
    }
}
