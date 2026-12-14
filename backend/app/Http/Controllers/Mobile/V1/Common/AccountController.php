<?php

namespace App\Http\Controllers\Mobile\V1\Common;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Account profile for staff accounts (Admin, Ministry, Department, ZCC).
 * Artists and Engagement Partners edit their own profile screens instead.
 *
 *   GET account     profile + ZCC details
 *   PUT account     update name, gender, contact, city
 */
class AccountController extends MobileController
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user()->loadMissing('role');
        $zcc = ZccScope::isZcc($user) ? ZccScope::centre($user) : null;

        return $this->ok([
            'user' => [
                'id' => $user->id,
                'regno' => $user->regno,
                'role' => $user->role?->name,
                'firstname' => $user->firstname,
                'lastname' => $user->lastname,
                'full_name' => $user->full_name,
                'gender' => $user->gender !== null ? (string) $user->gender : '',
                'email' => $user->email,
                'mobile' => $user->mobile,
                // Email and mobile are the login IDs: they cannot be changed here (as the web).
                'email_locked' => true,
                'mobile_locked' => true,
                'email_verified' => (bool) ($user->email_verified_at && $user->email),
                'mobile_verified' => (bool) ($user->mobile_verified_at && $user->mobile),
                'designation' => $user->designation,
                'city' => $user->city,
                'pincode' => $user->pincode,
                'address' => $user->address,
            ],
            'genders' => collect(genderOptions())->map(fn ($l, $v) => ['value' => (string) $v, 'label' => $l])->values(),
            'zcc' => $zcc ? [
                'code' => $zcc->code,
                'name' => $zcc->name,
                'headquarters' => $zcc->headquarters,
                'contact_person' => $zcc->contact_person,
                'contact_email' => $zcc->contact_email,
                'contact_mobile' => $zcc->contact_mobile,
                'states' => DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')
                    ->where('z.zcc_id', $zcc->id)->orderBy('s.StateName')->pluck('s.StateName'),
            ] : null,
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $user = User::query()->findOrFail($request->user()->id);
        abort_if(in_array((int) $user->role_id, [...self::ARTIST_ROLES, self::PARTNER_ROLE], true), 403,
            'Use My Profile to update an artist or organisation profile.');

        $data = $request->validate([
            'firstname' => ['required', 'string', 'max:100', 'regex:/^[\pL\s.]+$/u'],
            'lastname' => ['required', 'string', 'max:100', 'regex:/^[\pL\s.]+$/u'],
            'gender' => ['required', Rule::in(array_map('strval', array_keys(genderOptions())))],
            // Email and mobile (the login IDs) cannot be changed here: any value sent is ignored (as the web).
            'designation' => ['nullable', 'string', 'max:255'],
            'city' => ['required', 'string', 'max:255'],
            'pincode' => ['nullable', 'regex:/^[1-9][0-9]{5}$/'],
            'address' => ['nullable', 'string', 'max:255'],
        ], [
            'pincode.regex' => 'Enter a valid 6-digit PIN code.',
        ]);

        $first = trim($data['firstname']);
        $last = trim($data['lastname']);
        $user->forceFill([
            'firstname' => $first,
            'lastname' => $last,
            'full_name' => trim("$first $last"),
            'gender' => $data['gender'],
            'designation' => $data['designation'] ?? null,
            'city' => trim($data['city']),
            'pincode' => $data['pincode'] ?? null,
            'address' => $data['address'] ?? null,
            'updated_by' => $user->id,
        ])->save();

        return $this->ok(null, 'Your profile has been updated successfully.');
    }
}
