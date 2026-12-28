<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\ArtistProfileRevision;
use App\Models\EngagementPartnerProfile;
use App\Models\LoginHistory;
use App\Models\User;
use App\Services\TwoFactorService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password as PasswordRules;
use Jenssegers\Agent\Agent;
use Tymon\JWTAuth\Exceptions\JWTException;
use Tymon\JWTAuth\Exceptions\TokenExpiredException;

/**
 * Stateless JWT authentication for the Next.js frontend.
 *
 *   POST /api/v1/auth/login     { login, password }        -> token + user,
 *                               or { two_factor: { challenge, channel, destination, ... } }
 *                               while two-step login is on (TwoFactorService)
 *   POST /api/v1/auth/login/two-factor         { challenge, otp } -> token + user
 *   POST /api/v1/auth/login/two-factor/resend  { challenge }
 *   POST /api/v1/auth/register  { account_type, first_name, ... } -> user
 *   POST /api/v1/auth/refresh   (Bearer, may be expired)    -> new token + user
 *   GET  /api/v1/auth/me        (Bearer)                    -> user
 *   POST /api/v1/auth/logout    (Bearer)                    -> revokes token
 *   POST /api/v1/auth/switch-account { account_id } (Bearer) -> token + user of a
 *                               linked account (Individual Artist <-> the groups it owns)
 */
class AuthController extends Controller
{
    use ApiResponse;

    /** countries.id of India (Opportunity Hub is India-only). */
    private const INDIA = 104;

    /** Self-registration account types -> roles.role_id */
    private const ACCOUNT_TYPE_ROLES = [
        // Artist / Group registration
        'artist'       => 5, // Artist
        'group'        => 6, // Artist Group
        'organisation' => 7, // Artist Institution (Organisation / Institute) - artist side
        // Engagement Partner registration (hotels, organisers, corporates, ...)
        'partner'      => EngagementPartnerProfile::ROLE,
    ];

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login'    => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:255'],
        ] + CaptchaController::rules(), [
            'login.required'    => 'Please enter your registered mobile number or email.',
            'password.required' => 'Please enter your password.',
        ] + CaptchaController::messages());

        $login = trim($data['login']);
        $isEmail = filter_var($login, FILTER_VALIDATE_EMAIL) !== false;

        // Groups owned by an Individual Artist share the owner's mobile and are
        // reached only through the owner's login (POST auth/switch-account).
        $query = User::with('role')->whereNull('owner_user_id');
        $isEmail
            ? $query->where('email', mb_strtolower($login)) // DPDP: matched through users.email_hash
            : $query->where('mobile', $login);

        // mobile is not unique in the users table; refuse to guess.
        $matches = $query->limit(2)->get();
        if (!$isEmail && $matches->count() > 1) {
            return $this->error(
                'This mobile number is linked to more than one account. Please sign in with your email.',
                422,
                'ambiguous_login'
            );
        }

        $user = $matches->first();
        if (!$user || !$user->verifyPassword($data['password'])) {
            return $this->error('Invalid credentials. Please try again.', 401, 'invalid_credentials');
        }

        if ($reason = $user->accountBlockReason()) {
            return $this->error($reason, 403, 'account_blocked');
        }

        // Two-step login on for this user's role: no token yet, the OTP step
        // follows (POST auth/login/two-factor with the challenge id).
        if (TwoFactorService::requiredFor($user)) {
            $result = app(TwoFactorService::class)->challenge($user);
            if (! $result['ok']) {
                return $this->error($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
            }

            return $this->success(['two_factor' => $result['data']], $result['message']);
        }

        return $this->completeLogin($request, $user);
    }

    /** Second step of a two-step login: { challenge, otp } -> token + user. */
    public function twoFactorVerify(Request $request): JsonResponse
    {
        $data = $request->validate([
            'challenge' => ['required', 'string', 'max:128'],
            'otp'       => ['required', 'digits:6'],
        ], [
            'otp.required' => 'Please enter the verification code.',
            'otp.digits'   => 'The verification code has 6 digits.',
        ]);

        $result = app(TwoFactorService::class)->verifyChallenge($data['challenge'], $data['otp']);
        if (! $result['ok']) {
            return $this->error($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
        }

        return $this->completeLogin($request, $result['user']);
    }

    /** Send the login verification code again: { challenge }. */
    public function twoFactorResend(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => ['required', 'string', 'max:128']]);

        $result = app(TwoFactorService::class)->resendChallenge($data['challenge']);
        if (! $result['ok']) {
            return $this->error($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
        }

        return $this->success($result['data'], $result['message']);
    }

    private function completeLogin(Request $request, User $user): JsonResponse
    {
        $token = auth('api')->login($user);

        $user->forceFill(['last_login_at' => now()])->save();
        $this->recordLogin($request, $user);

        return $this->tokenResponse($token, $user, 'Logged in successfully.');
    }

    /** Letters (any script), spaces, dots, apostrophes, hyphens. */
    private const PERSON_NAME = "regex:/^[\pL\pM\s.'-]+$/u";

    /** Group / organisation names: also digits and & , ( ) / */
    private const ORG_NAME = "regex:/^[\pL\pM\pN\s&.,'()\/-]+$/u";

    /**
     * Basic self-registration (spec: Opportunity Hub_Forms.xlsx). Fields by
     * account_type:
     *   artist:       first_name, last_name
     *   group:        group_name, first_name, last_name          (leader)
     *   organisation: organisation_name, organisation_type,
     *                 first_name, last_name, designation          (authorised contact)
     *   partner:      organisation_name, partner_type, designation?, description,
     *                 address, official_email?, contact_number?, website?,
     *                 social_links? (JSON [{platform, value}], see AppSupportSocialLinks),
     *                 logo?   (organisation profile; the supporting document is added after login;
     *                 multipart when a file is attached)
     * Common: mobile, email, email_otp_token (when email OTP is on, see
     * config/otp.php), password + confirmation, terms, privacy, captcha.
     * Detailed profiles are completed after login.
     */
    public function register(Request $request): JsonResponse
    {
        $type = (string) $request->input('account_type');
        $otpOn = RegistrationController::enabled('email');
        $mobileOtpOn = RegistrationController::enabled('mobile');

        $rules = [
            'account_type'    => ['required', 'in:' . implode(',', array_keys(self::ACCOUNT_TYPE_ROLES))],
            'first_name'      => ['required', 'string', 'max:100', self::PERSON_NAME],
            'last_name'       => ['required', 'string', 'max:100', self::PERSON_NAME],
            'mobile'          => ['required', 'regex:/^[6-9][0-9]{9}$/', 'unique:users,mobile'],
            'email'           => ['required', 'email:rfc', 'max:255', 'unique:users,email'],
            'email_otp_token' => [$otpOn ? 'required' : 'nullable', 'string', 'max:128'],
            'mobile_otp_token' => [$mobileOtpOn ? 'required' : 'nullable', 'string', 'max:128'],
            'password'        => ['required', 'string', 'max:72', 'confirmed', PasswordRules::min(8)->letters()->numbers()],
            'terms'           => ['accepted'],
            'privacy'         => ['accepted'],
            // DPDP: accuracy declaration (separate checkbox) and the optional public directory consent (artists).
            'declaration'     => ['accepted'],
            'public_profile'  => ['nullable', 'boolean'],
            // Location, same rules as the My Profile / Organisation Profile forms, so the
            // account is mapped to its Zonal Cultural Centre from day one.
            'state_id'        => ['required', 'integer', Rule::exists('states', 'id')],
            'district_id'     => ['required', 'integer', Rule::exists('districts', 'id')
                ->where('StateCode', DB::table('states')->where('id', $request->integer('state_id'))->value('StateCode') ?? -1)],
            // City / Town / Village and PIN Code are required for every account type.
            'city'            => ['required', 'string', 'max:100', "regex:/^[\pL\pM\pN\s.,'()\/-]+$/u"],
            'pincode'         => ['required', 'regex:/^[1-9][0-9]{5}$/'],
        ];
        if ($type === 'group') {
            $rules['group_name'] = ['required', 'string', 'max:150', self::ORG_NAME];
        }
        if ($type === 'organisation') {
            $rules['organisation_name'] = ['required', 'string', 'max:200', self::ORG_NAME];
            $rules['organisation_type'] = ['required', 'in:' . implode(',', RegistrationController::ORGANISATION_TYPES)];
            $rules['designation'] = ['required', 'string', 'max:100', self::ORG_NAME];
        }
        if ($type === 'partner') {
            $rules['organisation_name'] = ['required', 'string', 'max:200', self::ORG_NAME];
            $rules['partner_type'] = ['required', 'in:' . implode(',', EngagementPartnerProfile::TYPES)];
            $rules['designation'] = ['nullable', 'string', 'max:100', self::ORG_NAME];
            // The full organisation profile is captured at sign-up (same rules as
            // Update Profile). Official email / contact number default to the
            // login email / mobile when left blank.
            $rules += EngagementPartnerProfile::organisationRules();
            $rules['official_email'][0] = 'nullable';
            $rules['contact_number'][0] = 'nullable';
            EngagementPartnerProfile::prepareSocialInput($request);
        }

        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);

        $data = $request->validate($rules + CaptchaController::rules(), CaptchaController::messages() + EngagementPartnerProfile::MESSAGES + [
            'first_name.required'        => 'Please enter the first name.',
            'last_name.required'         => 'Please enter the last name.',
            'first_name.regex'           => 'First name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'last_name.regex'            => 'Last name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'group_name.required'        => 'Please enter the group name.',
            'group_name.regex'           => 'Group name contains characters that are not allowed.',
            'organisation_name.required' => 'Please enter the organisation / institute name.',
            'organisation_name.regex'    => 'Organisation name contains characters that are not allowed.',
            'organisation_type.required' => 'Please select the organisation type.',
            'organisation_type.in'       => 'Please select a valid organisation type.',
            'partner_type.required'      => 'Please select the engagement partner type.',
            'partner_type.in'            => 'Please select a valid engagement partner type.',
            'designation.required'       => 'Please enter the designation.',
            'mobile.required'            => 'Please enter the mobile number.',
            'mobile.regex'               => 'Please enter a valid 10-digit Indian mobile number.',
            'mobile.unique'              => 'This mobile number is already registered.',
            'email.unique'               => 'This email address is already registered.',
            'email_otp_token.required'   => 'Please verify your email address with the OTP.',
            'mobile_otp_token.required'  => 'Please verify your mobile number with the OTP.',
            'password.confirmed'         => 'Password and Confirm Password must match.',
            'terms.accepted'             => 'Please accept the Terms & Conditions and the Privacy Policy.',
            'privacy.accepted'           => 'Please consent to the processing of your personal data as described in the Privacy Policy.',
            'declaration.accepted'       => 'Please confirm that the information you have provided is accurate.',
            'state_id.required'          => 'Please select the State / UT.',
            'state_id.exists'            => 'Please select a valid State / UT.',
            'district_id.required'       => 'Please select the district.',
            'district_id.exists'         => 'Please select a district of the selected State / UT.',
            'city.required'              => 'Please enter the city / town.',
            'city.regex'                 => 'City / town contains characters that are not allowed.',
            'pincode.required'           => 'Please enter the PIN code.',
            'pincode.regex'              => 'Please enter a valid 6-digit PIN code.',
        ]);

        $clean = fn (?string $v) => $v === null ? null : preg_replace('/\s+/', ' ', trim($v));

        if ($type === 'group') {
            $groupName = $clean($data['group_name']);
            // No second active account for the same group name.
            $taken = User::where('role_id', 6)->where('active', 1)
                    ->whereRaw('LOWER(account_name) = ?', [mb_strtolower($groupName)])->exists()
                || DB::table('artist_group_details')->whereRaw('LOWER(group_name) = ?', [mb_strtolower($groupName)])->exists();
            if ($taken) {
                return $this->error('A group with this name is already registered.', 422, 'validation_error', [
                    'group_name' => ['A group with this name is already registered.'],
                ]);
            }
        }

        // Single use: spend the verified-OTP tokens only after everything else passed.
        if ($otpOn && !RegistrationController::consumeToken('email', $data['email_otp_token'] ?? null, $data['email'])) {
            return $this->error('Your email verification has expired. Please verify the email again.', 422, 'validation_error', [
                'email_otp' => ['Your email verification has expired. Please verify the email again.'],
            ]);
        }
        if ($mobileOtpOn && !RegistrationController::consumeToken('mobile', $data['mobile_otp_token'] ?? null, $data['mobile'])) {
            return $this->error('Your mobile verification has expired. Please verify the mobile number again.', 422, 'validation_error', [
                'mobile_otp' => ['Your mobile verification has expired. Please verify the mobile number again.'],
            ]);
        }

        $first = $clean($data['first_name']);
        $last = $clean($data['last_name']);

        // Partner logo: stored before the transaction and
        // removed again if the account could not be created.
        $uploads = [];
        if ($type === 'partner') {
            foreach (['logo'] as $f) {
                if ($request->hasFile($f)) {
                    $uploads[$f] = EngagementPartnerProfile::storeUpload($request->file($f));
                }
            }
        }

        try {
            $user = $this->createAccount($data, $type, $first, $last, $clean, $otpOn, $mobileOtpOn, $uploads);
        } catch (\Throwable $e) {
            foreach ($uploads as $path) {
                Storage::disk('public_uploads')->delete($path);
            }
            throw $e;
        }

        // DPDP: consent given on the registration form (always logged).
        app(\App\Services\ConsentService::class)->record($user, ['terms' => true, 'privacy_notice' => true, 'accuracy' => true]
            + ($type === 'partner' ? [] : ['public_directory' => $request->boolean('public_profile')]),
            \App\Services\ConsentService::SOURCE_REGISTRATION, $request, force: true);

        // "Registration successful" email + SMS (Administration -> Email & SMS Templates).
        \App\Services\MessageTemplateService::later(fn ($t) => $t->registered($user));

        return $this->success(
            ['user' => $this->userPayload($user->load('role'))],
            'Your '.config('portal.name').' account has been created successfully.',
            201
        );
    }

    /** @param array<string, string> $uploads stored partner files (logo) */
    private function createAccount(array $data, string $type, string $first, string $last, \Closure $clean, bool $otpOn, bool $mobileOtpOn, array $uploads): User
    {
        return DB::transaction(function () use ($data, $type, $first, $last, $clean, $otpOn, $mobileOtpOn, $uploads) {
            $user = new User();
            $user->forceFill([
                'role_id'             => self::ACCOUNT_TYPE_ROLES[$type],
                'firstname'           => $first,
                'lastname'            => $last,
                'full_name'           => trim("$first $last"),
                'account_name'        => match ($type) {
                    'group'                   => $clean($data['group_name']),
                    'organisation', 'partner' => $clean($data['organisation_name']),
                    default                   => null,
                },
                'organisation_type'   => match ($type) {
                    'organisation' => $data['organisation_type'],
                    'partner'      => $data['partner_type'],
                    default        => null,
                },
                'designation'         => in_array($type, ['organisation', 'partner'], true) ? $clean($data['designation'] ?? null) : null,
                'address'             => $type === 'partner' ? $clean($data['address'] ?? null) : null,
                'country_id'          => self::INDIA,
                'state'               => (int) $data['state_id'],
                'district'            => (int) $data['district_id'],
                // Same State in art_regions, used by older Artist Management screens.
                'region_id'           => ZccScope::regionForState((int) $data['state_id']),
                'city'                => $clean($data['city'] ?? null) ?: null,
                'pincode'             => $data['pincode'] ?? null,
                'email'               => $data['email'],
                'mobile'              => $data['mobile'],
                'password'            => Hash::make($data['password']),
                'email_verified_at'   => $otpOn ? now() : null,
                'mobile_verified_at'  => $mobileOtpOn ? now() : null,
                'terms_accepted_at'   => now(),
                'privacy_accepted_at' => now(),
                'policy_version'      => (string) config('app.policy_version'),
                // Basic self-registration: the user can log in straight away and
                // completes the detailed profile from the dashboard. Artist accounts
                // start Pending (0) and become Approved (1) only when their Zonal
                // Cultural Centre / an Admin approves them (User::accountBlockReason
                // lets pending artists sign in). Engagement Partners are not reviewed.
                'active'              => 1,
                'verified_status'     => $type === 'partner' ? 1 : 0,
            ])->save();

            $user->forceFill(['regno' => generateRegistrationNumber($user->id, self::ACCOUNT_TYPE_ROLES[$type])])->save();

            if ($type === 'partner') {
                // Engagement Partners get their own profile record (never an
                // artist_institution_details row), filled from the sign-up form.
                $profile = EngagementPartnerProfile::query()->create([
                    'user_id'           => $user->id,
                    'organisation_name' => $clean($data['organisation_name']),
                    'partner_type'      => $data['partner_type'],
                    'contact_person'    => trim("$first $last"),
                    'designation'       => $clean($data['designation'] ?? null) ?: null,
                    'description'       => trim((string) ($data['description'] ?? '')) ?: null,
                    'address'           => $clean($data['address'] ?? null) ?: null,
                    'state_id'          => (int) $data['state_id'],
                    'district_id'       => (int) $data['district_id'],
                    'city'              => $clean($data['city'] ?? null) ?: null,
                    'pincode'           => $data['pincode'] ?? null,
                    'official_email'    => mb_strtolower(trim((string) ($data['official_email'] ?? ''))) ?: $data['email'],
                    'contact_number'    => trim((string) ($data['contact_number'] ?? '')) ?: $data['mobile'],
                    'website'           => trim((string) ($data['website'] ?? '')) ?: null,
                    ...EngagementPartnerProfile::socialValues($data),
                    'logo_path'         => $uploads['logo'] ?? null,
                ]);
                if ($profile->isComplete()) {
                    $profile->forceFill(['completed_at' => now()])->save();
                    $user->forceFill(['profile_completed' => 1])->save();
                }
            }

            return $user;
        });
    }

    public function me(Request $request): JsonResponse
    {
        return $this->success(['user' => $this->userPayload($request->user()->loadMissing('role'))]);
    }

    /**
     * Swap a (possibly expired) token for a new one, as long as it is still
     * inside the refresh window (JWT_REFRESH_TTL). The old token is blacklisted.
     */
    public function refresh(): JsonResponse
    {
        $guard = auth('api');

        try {
            $token = $guard->refresh();
        } catch (TokenExpiredException) {
            return $this->error('Your session has expired. Please log in again.', 401, 'refresh_expired');
        } catch (JWTException) {
            return $this->error('Invalid authentication token.', 401, 'token_invalid');
        }

        $user = $guard->setToken($token)->user();
        if (!$user) {
            return $this->error('User no longer exists.', 401, 'token_invalid');
        }

        $user->load('role');
        if ($reason = $user->accountBlockReason()) {
            $guard->setToken($token)->invalidate(true);
            return $this->error($reason, 403, 'account_blocked');
        }

        return $this->tokenResponse($token, $user, 'Token refreshed.');
    }

    /**
     * Switch the session to a linked account: an Individual Artist and the
     * Artist Groups it owns share one login. The current token is revoked and
     * a token for the chosen account is returned.
     */
    public function switchAccount(Request $request): JsonResponse
    {
        $data = $request->validate(['account_id' => ['required', 'integer']]);
        $current = $request->user();

        $target = $current->linkedAccounts()->firstWhere('id', (int) $data['account_id']);
        if (! $target) {
            return $this->error('You cannot switch to this account.', 403, 'forbidden');
        }
        if ((int) $target->id === (int) $current->id) {
            return $this->error('You are already using this account.', 422, 'validation_error');
        }
        $target->loadMissing('role');
        if ($reason = $target->accountBlockReason()) {
            return $this->error($reason, 403, 'account_blocked');
        }

        $guard = auth('api');
        $old = $guard->getToken();
        $token = $guard->login($target);
        if ($old) {
            try {
                $guard->setToken($old)->invalidate(true);
            } catch (JWTException) {
                // Already invalid - nothing to revoke.
            }
        }

        LoginHistory::where('user_id', $current->id)->whereNull('logged_out_at')->latest('id')->limit(1)
            ->update(['logged_out_at' => now()]);
        $target->forceFill(['last_login_at' => now()])->save();
        $this->recordLogin($request, $target);

        return $this->tokenResponse((string) $token, $target, 'Switched to '.($target->account_name ?: $target->full_name).'.');
    }

    public function logout(Request $request): JsonResponse
    {
        $userId = $request->user()?->id;

        try {
            // forceForever: revoke immediately, ignoring JWT_BLACKLIST_GRACE_PERIOD
            // (the grace period is only meant for tokens replaced by /refresh).
            auth('api')->logout(true);
        } catch (JWTException) {
            // Already invalid - nothing to revoke.
        }

        if ($userId) {
            LoginHistory::where('user_id', $userId)
                ->whereNull('logged_out_at')
                ->latest('id')
                ->limit(1)
                ->update(['logged_out_at' => now()]);
        }

        return $this->success(null, 'Logged out successfully.');
    }

    // ---------------------------------------------------------------------

    private function tokenResponse(string $token, User $user, string $message): JsonResponse
    {
        $ttlMinutes = (int) config('jwt.ttl');

        return $this->success([
            'access_token' => $token,
            'token_type'   => 'bearer',
            'expires_in'   => $ttlMinutes * 60,               // seconds
            'refresh_ttl'  => (int) config('jwt.refresh_ttl') * 60, // seconds
            'user'         => $this->userPayload($user),
        ], $message);
    }

    /** The only user fields the frontend receives. */
    private function userPayload(User $user): array
    {
        $name = $user->full_name ?: trim(($user->firstname ?? '') . ' ' . ($user->lastname ?? ''));

        return [
            'id'        => $user->id,
            'regno'     => $user->regno,
            'name'      => $name,
            // An owned group has no login email of its own: show the owner's.
            'email'     => $user->email ?: $user->owner?->email,
            'mobile'    => $user->mobile,
            'role'      => [
                'id'   => (int) $user->role_id,
                'name' => $user->role?->name,
            ],
            'last_login_at' => optional($user->last_login_at)->toIso8601String(),
            // Artist accounts: until the profile is completed (or an update is
            // waiting for review) the Next.js artist console only opens My Profile.
            'profile_completed' => (bool) $user->profile_completed,
            'profile_pending'   => $this->profilePending($user),
            // Accounts this login can switch between (Individual Artist + its groups).
            'accounts'          => $this->accountsPayload($user),
            // Group opened from its owner's login: no password / login of its own.
            'linked_account'    => (bool) $user->owner_user_id,
            // Suspended: signed in read-only; the console shows this notice.
            'account_status'    => \App\Support\AccountStatus::effective($user),
            'account_notice'    => \App\Support\AccountStatus::suspendedNotice($user),
        ];
    }

    /** @return list<array<string, mixed>> empty unless the login has more than one account */
    private function accountsPayload(User $user): array
    {
        if (! in_array((int) $user->role_id, [5, 6], true)) {
            return [];
        }
        $accounts = $user->linkedAccounts();
        if ($accounts->count() < 2) {
            return [];
        }

        return $accounts->map(fn (User $a) => [
            'id'      => $a->id,
            'regno'   => $a->regno,
            'name'    => $a->account_name ?: ($a->full_name ?: trim(($a->firstname ?? '').' '.($a->lastname ?? ''))),
            'role'    => $a->role?->name ?? ((int) $a->role_id === 6 ? 'Artist Group' : 'Artist'),
            'current' => (int) $a->id === (int) $user->id,
        ])->values()->all();
    }

    /** Artist with an incomplete profile whose update request is waiting for review. */
    private function profilePending(User $user): bool
    {
        if ($user->profile_completed || ! in_array((int) $user->role_id, [5, 6, 7], true)) {
            return false;
        }

        return ArtistProfileRevision::query()
            ->where('user_id', $user->id)
            ->where('status', ArtistProfileRevision::STATUS_SUBMITTED)
            ->exists();
    }

    private function recordLogin(Request $request, User $user): void
    {
        try {
            $agent = new Agent();
            $agent->setUserAgent($request->userAgent());

            LoginHistory::create([
                'user_id'      => $user->id,
                'regno'        => $user->regno,
                'ip_address'   => $request->ip(),
                'user_agent'   => $request->userAgent(),
                'device'       => $agent->device(),
                'browser'      => $agent->browser(),
                'platform'     => $agent->platform(),
                'is_success'   => true,
                'logged_in_at' => now(),
            ]);
        } catch (\Throwable $e) {
            Log::error('Login history error: ' . $e->getMessage());
        }
    }
}
