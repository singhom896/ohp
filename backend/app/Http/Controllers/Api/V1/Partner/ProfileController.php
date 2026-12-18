<?php

namespace App\Http\Controllers\Api\V1\Partner;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Models\EngagementPartnerProfile as Profile;
use App\Models\User;
use App\Services\ConsentService;
use App\Support\RegisteredLocation;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/**
 * Engagement Partner "Update Profile" (/partner/profile, Topbar menu): the
 * organisation profile and the account / login details in one form. Replaces
 * the separate "Organisation Profile" module; open to every role-11 account
 * (PartnerScope), like the generic Update Profile page.
 *
 *   GET  /partner/profile    profile, account, completion, options
 *   POST /partner/profile    multipart; save progress (action=draft) or save (action=save).
 *                            "save" requires every required field; "draft" only checks what is filled.
 */
class ProfileController extends Controller
{
    use ApiResponse, ConsoleScope, PartnerScope;

    private const PERSON_NAME = "regex:/^[\pL\pM\s.'-]+$/u";

    public function show(Request $request): JsonResponse
    {
        $partner = $this->partner($request)->loadMissing('role');

        return $this->success($this->payload($this->profile($partner), $partner) + [
            'options' => [
                'partner_types' => Profile::TYPES,
                'genders'       => collect(genderOptions())->map(fn ($label, $value) => ['value' => (string) $value, 'label' => $label])->values(),
                'states'        => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
                'districts'     => DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
                    ->orderBy('d.DistrictName')->get(['d.id', 's.id as state_id', 'd.DistrictName as name']),
            ],
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $partner = $this->partner($request);
        $profile = $this->profile($partner);
        $final = $request->input('action', 'save') === 'save';
        // State / UT and District given at registration are kept as they are.
        $request->merge(RegisteredLocation::locked($partner));
        $stateCode = DB::table('states')->where('id', $request->integer('state_id'))->value('StateCode');
        $req = $final ? 'required' : 'nullable';
        $emailLocked = $partner->email_verified_at && $partner->email;
        $mobileLocked = $partner->mobile_verified_at && $partner->mobile;
        Profile::prepareSocialInput($request);

        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);

        $data = $request->validate([
            // Account / login (users table).
            'first_name'        => ['required', 'string', 'max:100', self::PERSON_NAME],
            'last_name'         => ['required', 'string', 'max:100', self::PERSON_NAME],
            'gender'            => ['nullable', Rule::in(array_map('strval', array_keys(genderOptions())))],
            // A verified email / mobile is locked: it can be re-sent unchanged only.
            'email'             => $emailLocked
                ? ['required', Rule::in([mb_strtolower((string) $partner->email)])]
                : ['required', 'email:rfc', 'max:255', Rule::unique('users', 'email')->ignore($partner->id)],
            'mobile'            => $mobileLocked
                ? ['required', Rule::in([(string) $partner->mobile])]
                : ['required', 'regex:/^[6-9][0-9]{9}$/', Rule::unique('users', 'mobile')->ignore($partner->id)],
            // Organisation (engagement_partner_profiles).
            'organisation_name' => ['required', 'string', 'max:200', "regex:/^[\pL\pM\pN\s&.,'()\/-]+$/u"],
            'partner_type'      => ['required', Rule::in(Profile::TYPES)],
            'designation'       => ['nullable', 'string', 'max:100'],
            'state_id'          => [$req, 'integer', Rule::exists('states', 'id')],
            'district_id'       => [$req, 'integer', Rule::exists('districts', 'id')->where('StateCode', $stateCode ?? -1)],
            'city'              => [$req, 'string', 'max:100'],
            'pincode'           => [$req, 'regex:/^[1-9][0-9]{5}$/'],
            'remove_logo'       => ['nullable', 'boolean'],
            'remove_document'   => ['nullable', 'boolean'],
            // DPDP Declaration & Consent (required to save the profile; "Save Progress" may skip them).
            'declaration'       => [$final ? 'accepted' : 'nullable'],
            'privacy'           => [$final ? 'accepted' : 'nullable'],
        ] + Profile::organisationRules($final)
          + Profile::documentRules($final, (bool) $profile->document_path && ! $request->boolean('remove_document')), Profile::MESSAGES + [
            'first_name.regex'        => 'First name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'last_name.regex'         => 'Last name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'email.in'                => 'Your login email is verified and cannot be changed.',
            'email.unique'            => 'This email address is already registered.',
            'mobile.in'               => 'Your login mobile number is verified and cannot be changed.',
            'mobile.unique'           => 'This mobile number is already registered.',
            'mobile.regex'            => 'Enter a valid 10-digit Indian mobile number.',
            'pincode.regex'           => 'Enter a valid 6-digit PIN code.',
            'district_id.exists'      => 'Select a district of the selected State / UT.',
            'organisation_name.regex' => 'Organisation name contains characters that are not allowed.',
            'declaration.accepted'    => 'Please confirm that the information submitted is accurate.',
            'privacy.accepted'        => 'Please accept the Privacy Policy / data processing consent.',
        ], [
            'first_name' => 'first name', 'last_name' => 'last name', 'email' => 'login email', 'mobile' => 'login mobile number',
            'state_id' => 'State / UT', 'district_id' => 'district', 'pincode' => 'PIN code', 'official_email' => 'official email',
            'contact_number' => 'contact number', 'description' => 'organisation description', 'address' => 'registered address',
        ]);

        $squash = fn ($v) => is_string($v) ? (trim(preg_replace('/\s+/', ' ', $v)) ?: null) : $v;
        $first = $squash($data['first_name']);
        $last = $squash($data['last_name']);

        $old = [];
        $stored = [];
        try {
            DB::transaction(function () use ($request, $profile, $partner, $data, $squash, $first, $last, $emailLocked, $mobileLocked, &$old, &$stored) {
                $values = collect($data)->only([
                    'organisation_name', 'partner_type', 'designation', 'address', 'state_id', 'district_id', 'city', 'pincode',
                    'official_email', 'contact_number', 'website', 'document_name', 'document_no',
                ])->map($squash)->all();
                $values['description'] = isset($data['description']) ? (trim($data['description']) ?: null) : null;
                $values['contact_person'] = trim("$first $last");
                $values += Profile::socialValues($data);

                foreach (['logo' => 'logo_path', 'document' => 'document_path'] as $field => $column) {
                    if ($request->hasFile($field) || $request->boolean("remove_{$field}")) {
                        $old[] = $profile->{$column};
                        $values[$column] = $request->hasFile($field) ? ($stored[] = Profile::storeUpload($request->file($field), $field === 'document')) : null;
                    }
                }
                $profile->fill($values);
                $profile->completed_at = $profile->isComplete() ? ($profile->completed_at ?? now()) : null;
                $profile->save();

                // The account record carries the same name, type and location (used across the portal).
                $partner->forceFill([
                    'firstname' => $first, 'lastname' => $last, 'full_name' => trim("$first $last"),
                    'gender' => filled($data['gender'] ?? null) ? $data['gender'] : null,
                    'email' => $emailLocked ? $partner->email : $data['email'],
                    'mobile' => $mobileLocked ? $partner->mobile : $data['mobile'],
                    'account_name' => $profile->organisation_name, 'organisation_type' => $profile->partner_type,
                    'designation' => $profile->designation,
                    'state' => $profile->state_id, 'district' => $profile->district_id,
                    'region_id' => $profile->state_id ? ZccScope::regionForState((int) $profile->state_id) : $partner->region_id,
                    'city' => $profile->city, 'pincode' => $profile->pincode, 'address' => $profile->address,
                    'profile_completed' => $profile->completed_at ? 1 : 0,
                    'updated_by' => $partner->id,
                ])->save();
            });
        } catch (\Throwable $e) {
            collect($stored)->each(fn ($p) => \App\Support\KycStorage::delete($p));
            throw $e;
        }
        collect($old)->filter()->each(fn ($p) => \App\Support\KycStorage::delete($p));

        // DPDP: log the declaration and Privacy Policy consent given with this save.
        $consents = array_filter([
            'accuracy' => ! empty($data['declaration']) ? true : null,
            'privacy_notice' => ! empty($data['privacy']) ? true : null,
        ]);
        app(ConsentService::class)->record($partner, $consents, ConsentService::SOURCE_PROFILE, $request);
        if (! empty($data['privacy']) && ! $partner->privacy_accepted_at) {
            $partner->forceFill(['privacy_accepted_at' => now(), 'policy_version' => config('app.policy_version')])->save();
        }

        $profile->refresh();

        return $this->success($this->payload($profile, $partner->refresh()->loadMissing('role')), $profile->completed_at
            ? 'Your profile has been updated successfully.'
            : 'Progress saved. Complete the remaining required fields to post opportunities.');
    }

    private function payload(Profile $p, User $u): array
    {
        [$first, $last] = $this->contactName($p, $u);

        return [
            'profile' => [
                'first_name' => $first, 'last_name' => $last, 'gender' => $u->gender !== null ? (string) $u->gender : '',
                'email' => $u->email, 'mobile' => $u->mobile,
                'organisation_name' => $p->organisation_name, 'partner_type' => $p->partner_type, 'contact_person' => $p->contact_person,
                'designation' => $p->designation, 'description' => $p->description, 'address' => $p->address,
                'state_id' => $p->state_id ? (string) $p->state_id : '', 'district_id' => $p->district_id ? (string) $p->district_id : '',
                'city' => $p->city, 'pincode' => $p->pincode, 'official_email' => $p->official_email, 'contact_number' => $p->contact_number,
                'website' => $p->website,
                'logo' => $this->uploadUrl($p->logo_path), 'document' => $this->uploadUrl($p->document_path),
                'document_name' => $p->document_name, 'document_no' => $p->document_no,
            ],
            'account' => [
                'regno' => $u->regno, 'role' => $u->role?->name,
                // Verified email / mobile are shown read-only and cannot be changed.
                'email_verified' => (bool) ($u->email_verified_at && $u->email),
                'mobile_verified' => (bool) ($u->mobile_verified_at && $u->mobile),
            ],
            'social_links' => $p->social_links ?? [],
            // DPDP Declaration & Consent as last given (consent log), shown ticked on the form.
            'consents' => (function () use ($u) {
                $c = app(ConsentService::class)->current($u->id);

                return ['declaration' => $c['accuracy'] ?? false, 'privacy' => $c['privacy_notice'] ?? (bool) $u->privacy_accepted_at];
            })(),
            // Read-only fields: State / UT and District given at registration.
            'location_locked' => array_keys(RegisteredLocation::locked($u)),
            'completion' => $p->completion(),
            'complete' => $p->completed_at !== null,
            'verified' => $p->verified_at !== null,
            'missing' => collect(Profile::REQUIRED)->reject(fn ($f) => filled($p->{$f}))->values(),
        ];
    }

    /**
     * Contact person as first / last name. The old Organisation Profile edited a
     * single "contact person" field (users.full_name followed it, firstname /
     * lastname did not), so when they disagree the saved contact person wins.
     *
     * @return array{0: string, 1: string}
     */
    private function contactName(Profile $p, User $u): array
    {
        $first = (string) $u->firstname;
        $last = (string) $u->lastname;
        $contact = trim((string) $p->contact_person);
        if ($contact !== '' && mb_strtolower($contact) !== mb_strtolower(trim("$first $last"))) {
            $parts = preg_split('/\s+/', $contact);
            $last = count($parts) > 1 ? array_pop($parts) : '';
            $first = implode(' ', $parts);
        }

        return [$first, $last];
    }
}
