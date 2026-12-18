<?php

namespace App\Http\Controllers\Api\V1\Artist;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\ZonalCulturalCentre;
use App\Services\BookingService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Digital Registration Card (module /registration-card) for Artist / Group
 * accounts: registration ID, name, type, art forms, location, status and a
 * verification link to the public profile.
 *
 *   GET /artist/registration-card
 */
class RegistrationCardController extends Controller
{
    use ApiResponse;

    private const STATUS = [0 => 'Under Review', 1 => 'Registered & Verified', 2 => 'Not Verified', 3 => 'Changes Requested'];

    public function __construct(private readonly BookingService $bookings) {}

    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user && in_array((int) $user->role_id, OpportunityController::ROLES, true), 403, 'The registration card is available to Artist / Group accounts only.');
        $a = $this->bookings->artistInfo([$user->id])[$user->id];
        $status = (int) $user->verified_status;
        $approval = DB::table('artist_status_histories')->where('user_id', $user->id)->where('new_status', 1)->latest('id')->first(['created_at', 'created_by']);
        $individual = (int) $user->role_id === 5;
        $zcc = $status === 1 ? $this->verifyingZcc($user, $approval->created_by ?? null) : null;

        return $this->success([
            'regno' => $user->regno,
            // Individual artists: name and stage name are separate lines on the card.
            'name' => $individual ? $user->full_name : $a['name'],
            'individual' => $individual,
            'stage_name' => $individual ? (DB::table('artist_registrations')->where('user_id', $user->id)->value('stage_name') ?: null) : null,
            'holder' => $user->full_name,
            'type' => $a['type'],
            // Card colour: Individual green, Artist Group saffron (bhagwa), Organisation white.
            'type_key' => [5 => 'individual', 6 => 'group', 7 => 'organisation'][(int) $user->role_id] ?? 'individual',
            'art_forms' => $a['art_forms'],
            'location' => $a['location'],
            'photo' => $a['photo'],
            'status' => $status,
            'status_label' => $zcc ? "Verified by {$zcc}" : (self::STATUS[$status] ?? 'Under Review'),
            'valid' => $status === 1 && (int) $user->active === 1,
            'issued_on' => substr((string) ($approval->created_at ?? $user->created_at), 0, 10),
            'member_since' => substr((string) $user->created_at, 0, 10),
            'verify_url' => $status === 1 ? $this->bookings->frontendUrl('/artist-list/view?id='.$user->id) : null,
        ]);
    }

    /**
     * Name of the ZCC that approved the registration. When the approver is not
     * linked to a ZCC (e.g. a Super Admin): the first ZCC of the artist's State / UT.
     */
    private function verifyingZcc(User $artist, mixed $approverId): ?string
    {
        $zccId = $approverId ? DB::table('users')->where('id', $approverId)->whereIn('role_id', ZccScope::ROLES)->value('zcc_id') : null;

        return ($zccId ? ZonalCulturalCentre::query()->whereKey($zccId)->value('name') : null)
            ?? ZonalCulturalCentre::query()->whereIn('id', ZccScope::zccIdsFor($artist))->orderBy('position')->value('name');
    }
}
