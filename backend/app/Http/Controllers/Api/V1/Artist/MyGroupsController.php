<?php

namespace App\Http\Controllers\Api\V1\Artist;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Individual Artist (role 5) "My Artist Groups" (module /my-groups).
 *
 *   GET  /artist/my-groups   groups this artist created
 *   POST /artist/my-groups   { group_name } -> new Artist Group (role 6) account
 *
 * The group is a normal Artist Group account (profile, ZCC review, bookings)
 * owned by the artist (users.owner_user_id). It has no login of its own: the
 * artist opens it with "Switch account" (POST auth/switch-account). Leader
 * name, mobile and location are copied from the artist; the artist is added
 * to the group as its Lead Artist.
 */
class MyGroupsController extends Controller
{
    use ApiResponse;

    /** Group names: letters, digits and & , ( ) / . ' - (as on registration). */
    private const ORG_NAME = "regex:/^[\pL\pM\pN\s&.,'()\/-]+$/u";

    public function index(Request $request): JsonResponse
    {
        $artist = $this->artist($request);

        $names = DB::table('artist_group_details')->whereIn('user_id', $artist->ownedAccounts()->pluck('id'))->pluck('group_name', 'user_id');

        return $this->success([
            'items' => $artist->ownedAccounts()->get()->map(fn (User $g) => [
                'id'                => $g->id,
                'regno'             => $g->regno,
                'name'              => $names[$g->id] ?? $g->account_name,
                'verified_status'   => (int) $g->verified_status,
                'profile_completed' => (bool) $g->profile_completed,
                'created_at'        => optional($g->created_at)->toIso8601String(),
            ])->values(),
            'max' => config('portal.profile.max_groups'),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $artist = $this->artist($request);
        $data = $request->validate([
            'group_name' => ['required', 'string', 'max:150', self::ORG_NAME],
        ], [
            'group_name.required' => 'Please enter the group name.',
            'group_name.max'      => 'Group name may not be greater than 150 characters.',
            'group_name.regex'    => 'Group name contains characters that are not allowed.',
        ]);

        if ($artist->ownedAccounts()->count() >= config('portal.profile.max_groups')) {
            return $this->error('You can create up to '.config('portal.profile.max_groups').' artist groups.', 422, 'validation_error', [
                'group_name' => ['You can create up to '.config('portal.profile.max_groups').' artist groups.'],
            ]);
        }

        $name = trim(preg_replace('/\s+/u', ' ', $data['group_name']));
        // No second active account for the same group name (same rule as registration).
        $taken = User::where('role_id', 6)->where('active', 1)->whereRaw('LOWER(account_name) = ?', [mb_strtolower($name)])->exists()
            || DB::table('artist_group_details')->whereRaw('LOWER(group_name) = ?', [mb_strtolower($name)])->exists();
        if ($taken) {
            return $this->error('A group with this name is already registered.', 422, 'validation_error', [
                'group_name' => ['A group with this name is already registered.'],
            ]);
        }

        $group = DB::transaction(function () use ($artist, $name) {
            $group = new User();
            $group->forceFill([
                'role_id'             => 6,
                'owner_user_id'       => $artist->id,
                'firstname'           => $artist->firstname,
                'lastname'            => $artist->lastname,
                'full_name'           => $artist->full_name ?: trim(($artist->firstname ?? '').' '.($artist->lastname ?? '')),
                'account_name'        => $name,
                'country_id'          => $artist->country_id,
                'state'               => $artist->state,
                'district'            => $artist->district,
                'region_id'           => $artist->region_id ?: ($artist->state ? ZccScope::regionForState((int) $artist->state) : null),
                'city'                => $artist->city,
                'pincode'             => $artist->pincode,
                'preferred_zcc_id'    => $artist->preferred_zcc_id,
                // No login of its own: reached through the owner's login only.
                'email'               => null,
                'mobile'              => $artist->mobile,
                'mobile_verified_at'  => $artist->mobile_verified_at,
                'password'            => Hash::make(Str::random(40)),
                'terms_accepted_at'   => now(),
                'privacy_accepted_at' => now(),
                'policy_version'      => (string) config('app.policy_version'),
                'active'              => 1,
                'verified_status'     => 0,
                'created_by'          => $artist->id,
            ])->save();
            $group->forceFill(['regno' => generateRegistrationNumber($group->id, 6)])->save();

            DB::table('artist_group_members')->insert([
                'group_id' => $group->id, 'artist_id' => $artist->id, 'member_role' => 'Lead Artist',
                'created_at' => now(), 'updated_at' => now(),
            ]);

            return $group;
        });

        // DPDP: the owner's consent, given for the new group account they manage.
        app(\App\Services\ConsentService::class)->record($group, ['terms' => true, 'privacy_notice' => true],
            \App\Services\ConsentService::SOURCE_REGISTRATION, $request, force: true);

        return $this->success(
            ['group' => ['id' => $group->id, 'regno' => $group->regno, 'name' => $name]],
            'Artist group created. Switch to it to complete the group profile.',
            201
        );
    }

    private function artist(Request $request): User
    {
        $user = $request->user();
        abort_unless($user && (int) $user->role_id === 5 && ! $user->owner_user_id, 403, 'Only Individual Artists can create artist groups.');

        return $user;
    }
}
