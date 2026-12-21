<?php

namespace App\Http\Controllers\Mobile\V1\Auth;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Mail\ResetPasswordLinkMail;
use App\Models\EngagementPartnerProfile;
use App\Models\User;
use App\Services\OtpService;
use App\Support\ZccScope;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password as PasswordRules;
use Throwable;

/**
 * Mobile self-registration and password recovery (no login).
 *
 *   GET  auth/registration-options           form lists and OTP switches
 *   POST auth/otp/{channel}/send             { email } | { mobile }
 *   POST auth/otp/{channel}/verify           { email|mobile, otp }  -> { otp_token }
 *   POST auth/register                       multipart, see register()
 *   POST auth/forgot-password                { email, captcha, captcha_key }
 *   POST auth/reset-password                 { email, token, password, password_confirmation }
 *
 * Implemented for the mobile API only; it does not call any web API controller.
 * It shares the domain layer with the web (users table, App\Services\OtpService,
 * Laravel's password broker, App\Mail\ResetPasswordLinkMail), so an account or
 * a reset link works the same whichever client created it.
 */
class SignUpController extends MobileController
{
    private const INDIA = 104;

    /** account_type -> roles.role_id */
    private const ACCOUNT_TYPE_ROLES = ['artist' => 5, 'group' => 6, 'organisation' => 7, 'partner' => EngagementPartnerProfile::ROLE];

    public const ORGANISATION_TYPES = [
        'School',
        'College / University',
        'Central Government Ministry / Department',
        'State Government Department / Office',
        'Other Government Institution',
        'Other Private Organisation / Institution',
        'Cultural Institution',
    ];

    private const PERSON_NAME = "regex:/^[\pL\pM\s.'-]+$/u";
    private const ORG_NAME = "regex:/^[\pL\pM\pN\s&.,'()\/-]+$/u";

    private const GENERIC_SENT = 'If this email address is registered, a password reset link has been sent to it. Please check your inbox (and spam folder).';

    public function __construct(private readonly OtpService $otp) {}

    public function options(): JsonResponse
    {
        return $this->ok([
            'organisation_types' => self::ORGANISATION_TYPES,
            'partner_types' => EngagementPartnerProfile::TYPES,
            'social_platforms' => $this->socialPlatforms(),
            'social_max' => config('portal.profile.max_social_links'),
            'states' => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
            'districts' => DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
                ->orderBy('d.DistrictName')->get(['d.id', 's.id as state_id', 'd.DistrictName as name']),
            'policy_version' => (string) config('app.policy_version'),
            'email_otp_enabled' => OtpService::enabled('email'),
            'mobile_otp_enabled' => OtpService::enabled('mobile'),
            'otp_minutes' => config('portal.otp.minutes'),
            'resend_seconds' => config('portal.otp.resend_seconds'),
        ]);
    }

    public function sendOtp(Request $request, string $channel): JsonResponse
    {
        if ($off = $this->channelOff($channel)) {
            return $off;
        }
        $value = $this->identifier($request, $channel, true);

        return $this->otpResult($this->otp->send($channel, $value, OtpService::PURPOSE_REGISTRATION));
    }

    public function verifyOtp(Request $request, string $channel): JsonResponse
    {
        if ($off = $this->channelOff($channel)) {
            return $off;
        }
        $value = $this->identifier($request, $channel, false);
        $data = $request->validate(['otp' => ['required', 'digits:6']], [
            'otp.required' => 'Please enter the 6-digit OTP.',
            'otp.digits' => 'The OTP must be 6 digits.',
        ]);

        return $this->otpResult($this->otp->verify($channel, $value, $data['otp'], OtpService::PURPOSE_REGISTRATION));
    }

    /**
     * account_type artist | group | organisation | partner, first_name, last_name,
     * email, mobile, email_otp_token, mobile_otp_token, password(+confirmation),
     * terms, privacy, state_id, district_id, city, pincode, captcha, captcha_key;
     * group: group_name; organisation: organisation_name, organisation_type,
     * designation; partner: organisation_name, partner_type, designation and the
     * organisation profile fields, social_links [{platform, value}] (+ optional logo;
     * the supporting document is added after login in Update Profile).
     */
    public function register(Request $request): JsonResponse
    {
        $type = (string) $request->input('account_type');
        $emailOtp = OtpService::enabled('email');
        $mobileOtp = OtpService::enabled('mobile');
        $stateCode = DB::table('states')->where('id', $request->integer('state_id'))->value('StateCode') ?? -1;

        $rules = [
            'account_type' => ['required', Rule::in(array_keys(self::ACCOUNT_TYPE_ROLES))],
            'first_name' => ['required', 'string', 'max:100', self::PERSON_NAME],
            'last_name' => ['required', 'string', 'max:100', self::PERSON_NAME],
            'mobile' => ['required', 'regex:/^[6-9][0-9]{9}$/', 'unique:users,mobile'],
            'email' => ['required', 'email:rfc', 'max:255', 'unique:users,email'],
            'email_otp_token' => [$emailOtp ? 'required' : 'nullable', 'string', 'max:128'],
            'mobile_otp_token' => [$mobileOtp ? 'required' : 'nullable', 'string', 'max:128'],
            'password' => ['required', 'string', 'max:72', 'confirmed', PasswordRules::min(8)->letters()->numbers()],
            'terms' => ['accepted'],
            'privacy' => ['accepted'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('StateCode', $stateCode)],
            'city' => ['required', 'string', 'max:100', "regex:/^[\pL\pM\pN\s.,'()\/-]+$/u"],
            'pincode' => ['required', 'regex:/^[1-9][0-9]{5}$/'],
        ];
        if ($type === 'group') {
            $rules['group_name'] = ['required', 'string', 'max:150', self::ORG_NAME];
        }
        if ($type === 'organisation') {
            $rules['organisation_name'] = ['required', 'string', 'max:200', self::ORG_NAME];
            $rules['organisation_type'] = ['required', Rule::in(self::ORGANISATION_TYPES)];
            $rules['designation'] = ['required', 'string', 'max:100', self::ORG_NAME];
        }
        if ($type === 'partner') {
            $rules['organisation_name'] = ['required', 'string', 'max:200', self::ORG_NAME];
            $rules['partner_type'] = ['required', Rule::in(EngagementPartnerProfile::TYPES)];
            $rules['designation'] = ['nullable', 'string', 'max:100', self::ORG_NAME];
            $rules += EngagementPartnerProfile::organisationRules();
            $rules['official_email'][0] = 'nullable';
            $rules['contact_number'][0] = 'nullable';
            // social_links [{platform, value}] (older builds: facebook / instagram / twitter / youtube).
            $this->prepareSocialLinks($request);
        }

        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);

        $data = $request->validate($rules + MobileCaptcha::rules(), MobileCaptcha::messages() + EngagementPartnerProfile::MESSAGES + [
            'first_name.required' => 'Please enter the first name.',
            'last_name.required' => 'Please enter the last name.',
            'first_name.regex' => 'First name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'last_name.regex' => 'Last name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'group_name.required' => 'Please enter the group name.',
            'group_name.regex' => 'Group name contains characters that are not allowed.',
            'organisation_name.required' => 'Please enter the organisation / institute name.',
            'organisation_name.regex' => 'Organisation name contains characters that are not allowed.',
            'organisation_type.required' => 'Please select the organisation type.',
            'organisation_type.in' => 'Please select a valid organisation type.',
            'partner_type.required' => 'Please select the engagement partner type.',
            'partner_type.in' => 'Please select a valid engagement partner type.',
            'designation.required' => 'Please enter the designation.',
            'mobile.required' => 'Please enter the mobile number.',
            'mobile.regex' => 'Please enter a valid 10-digit Indian mobile number.',
            'mobile.unique' => 'This mobile number is already registered.',
            'email.unique' => 'This email address is already registered.',
            'email_otp_token.required' => 'Please verify your email address with the OTP.',
            'mobile_otp_token.required' => 'Please verify your mobile number with the OTP.',
            'password.confirmed' => 'Password and Confirm Password must match.',
            'terms.accepted' => 'Please accept the Terms & Conditions and the Privacy Policy.',
            'privacy.accepted' => 'Please accept the Terms & Conditions and the Privacy Policy.',
            'state_id.required' => 'Please select the State / UT.',
            'state_id.exists' => 'Please select a valid State / UT.',
            'district_id.required' => 'Please select the district.',
            'district_id.exists' => 'Please select a district of the selected State / UT.',
            'city.required' => 'Please enter the city / town.',
            'city.regex' => 'City / town contains characters that are not allowed.',
            'pincode.required' => 'Please enter the PIN code.',
            'pincode.regex' => 'Please enter a valid 6-digit PIN code.',
        ]);

        $clean = fn (?string $v) => $v === null ? null : preg_replace('/\s+/', ' ', trim($v));

        if ($type === 'group') {
            $name = mb_strtolower($clean($data['group_name']));
            $taken = User::where('role_id', 6)->where('active', 1)->whereRaw('LOWER(account_name) = ?', [$name])->exists()
                || DB::table('artist_group_details')->whereRaw('LOWER(group_name) = ?', [$name])->exists();
            if ($taken) {
                return $this->fail('A group with this name is already registered.', 422, 'validation_error', [
                    'group_name' => ['A group with this name is already registered.'],
                ]);
            }
        }

        // Verified-OTP tokens are single use: spent only after everything else passed.
        if ($emailOtp && ! $this->otp->consume('email', $data['email_otp_token'] ?? null, $data['email'], OtpService::PURPOSE_REGISTRATION)) {
            return $this->fail('Your email verification has expired. Please verify the email again.', 422, 'validation_error', [
                'email_otp' => ['Your email verification has expired. Please verify the email again.'],
            ]);
        }
        if ($mobileOtp && ! $this->otp->consume('mobile', $data['mobile_otp_token'] ?? null, $data['mobile'], OtpService::PURPOSE_REGISTRATION)) {
            return $this->fail('Your mobile verification has expired. Please verify the mobile number again.', 422, 'validation_error', [
                'mobile_otp' => ['Your mobile verification has expired. Please verify the mobile number again.'],
            ]);
        }

        $uploads = [];
        if ($type === 'partner') {
            // The supporting document is added after login in Update Profile (as the web).
            foreach (['logo'] as $f) {
                if ($request->hasFile($f)) {
                    $uploads[$f] = EngagementPartnerProfile::storeUpload($request->file($f));
                }
            }
        }

        try {
            $user = $this->createAccount($data, $type, $clean, $emailOtp, $mobileOtp, $uploads);
        } catch (Throwable $e) {
            foreach ($uploads as $path) {
                Storage::disk('public_uploads')->delete($path);
            }
            throw $e;
        }

        // DPDP: consent given on the registration form (always logged).
        app(\App\Services\ConsentService::class)->record($user, ['terms' => true, 'privacy_notice' => true],
            \App\Services\ConsentService::SOURCE_REGISTRATION, $request, force: true);

        // "Registration successful" email + SMS (Administration -> Email & SMS Templates).
        \App\Services\MessageTemplateService::later(fn ($t) => $t->registered($user));

        return $this->ok(['user' => AuthController::userPayload($user->load('role'))],
            'Your '.config('portal.name').' account has been created successfully. Please sign in.', 201);
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => ['required', 'email:rfc', 'max:255']] + MobileCaptcha::rules(), [
            'email.required' => 'Please enter your registered email address.',
            'email.email' => 'Please enter a valid email address.',
        ] + MobileCaptcha::messages());

        $user = User::query()->where('email', mb_strtolower(trim($data['email'])))->first(); // DPDP: via users.email_hash
        if (! $user) {
            return $this->ok(null, self::GENERIC_SENT);
        }

        $status = Password::broker()->sendResetLink(['email' => $user->email], fn (User $u, string $token) => $this->mailLink($u, $token));
        if ($status === Password::RESET_THROTTLED) {
            return $this->fail('A reset link was sent a few seconds ago. Please wait a moment before asking for another one.', 429, 'reset_throttled');
        }

        return $this->ok(null, self::GENERIC_SENT);
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email:rfc', 'max:255'],
            'token' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:72', 'confirmed', PasswordRules::min(8)->letters()->mixedCase()->numbers()->symbols()],
        ], [
            'password.required' => 'Please enter a new password.',
            'password.confirmed' => 'New password and confirm password do not match.',
        ]);

        $status = Password::broker()->reset($data, function (User $user, string $password) {
            $user->forceFill(['password' => Hash::make($password), 'updated_at' => now()])->save();
            event(new PasswordReset($user));
        });

        return match ($status) {
            Password::PASSWORD_RESET => $this->ok(null, 'Your password has been reset. You can now sign in with your new password.'),
            Password::INVALID_USER, Password::INVALID_TOKEN => $this->fail('This password reset link is invalid or has expired. Please request a new one.', 422, 'invalid_reset_link'),
            default => $this->fail('The password could not be reset. Please try again.', 422, 'reset_failed'),
        };
    }

    // ---------------------------------------------------------------------

    private function createAccount(array $data, string $type, \Closure $clean, bool $emailOtp, bool $mobileOtp, array $uploads): User
    {
        return DB::transaction(function () use ($data, $type, $clean, $emailOtp, $mobileOtp, $uploads) {
            $first = $clean($data['first_name']);
            $last = $clean($data['last_name']);
            $roleId = self::ACCOUNT_TYPE_ROLES[$type];

            $user = new User;
            $user->forceFill([
                'role_id' => $roleId,
                'firstname' => $first,
                'lastname' => $last,
                'full_name' => trim("$first $last"),
                'account_name' => match ($type) {
                    'group' => $clean($data['group_name']),
                    'organisation', 'partner' => $clean($data['organisation_name']),
                    default => null,
                },
                'organisation_type' => match ($type) {
                    'organisation' => $data['organisation_type'],
                    'partner' => $data['partner_type'],
                    default => null,
                },
                'designation' => in_array($type, ['organisation', 'partner'], true) ? $clean($data['designation'] ?? null) : null,
                'address' => $type === 'partner' ? $clean($data['address'] ?? null) : null,
                'country_id' => self::INDIA,
                'state' => (int) $data['state_id'],
                'district' => (int) $data['district_id'],
                'region_id' => ZccScope::regionForState((int) $data['state_id']),
                'city' => $clean($data['city'] ?? null) ?: null,
                'pincode' => $data['pincode'] ?? null,
                'email' => $data['email'],
                'mobile' => $data['mobile'],
                'password' => Hash::make($data['password']),
                'email_verified_at' => $emailOtp ? now() : null,
                'mobile_verified_at' => $mobileOtp ? now() : null,
                'terms_accepted_at' => now(),
                'privacy_accepted_at' => now(),
                'policy_version' => (string) config('app.policy_version'),
                // Artists start pending (0) until their ZCC / an admin approves them;
                // engagement partners are not reviewed.
                'active' => 1,
                'verified_status' => $type === 'partner' ? 1 : 0,
            ])->save();

            $user->forceFill(['regno' => generateRegistrationNumber($user->id, $roleId)])->save();

            if ($type === 'partner') {
                $profile = EngagementPartnerProfile::query()->create([
                    'user_id' => $user->id,
                    'organisation_name' => $clean($data['organisation_name']),
                    'partner_type' => $data['partner_type'],
                    'contact_person' => trim("$first $last"),
                    'designation' => $clean($data['designation'] ?? null) ?: null,
                    'description' => trim((string) ($data['description'] ?? '')) ?: null,
                    'address' => $clean($data['address'] ?? null) ?: null,
                    'state_id' => (int) $data['state_id'],
                    'district_id' => (int) $data['district_id'],
                    'city' => $clean($data['city'] ?? null) ?: null,
                    'pincode' => $data['pincode'] ?? null,
                    'official_email' => mb_strtolower(trim((string) ($data['official_email'] ?? ''))) ?: $data['email'],
                    'contact_number' => trim((string) ($data['contact_number'] ?? '')) ?: $data['mobile'],
                    'website' => trim((string) ($data['website'] ?? '')) ?: null,
                    ...EngagementPartnerProfile::socialValues($data),
                    'logo_path' => $uploads['logo'] ?? null,
                ]);
                if ($profile->isComplete()) {
                    $profile->forceFill(['completed_at' => now()])->save();
                    $user->forceFill(['profile_completed' => 1])->save();
                }
            }

            return $user;
        });
    }

    /** Emails the reset link (the web reset page; the app also accepts the link pasted in). */
    private function mailLink(User $user, string $token): void
    {
        $url = rtrim((string) config('app.frontend_url'), '/').'/reset-password?'.http_build_query(['token' => $token, 'email' => $user->email]);
        // Email switched off (EMAIL_ENABLED=false): nothing is sent, as the web.
        if (! \App\Services\EmailService::enabled()) {
            Log::info('Mobile: password reset email skipped: EMAIL_ENABLED=false', ['user_id' => $user->id]);

            return;
        }
        try {
            Mail::to($user->email)->send(new ResetPasswordLinkMail(
                name: (string) ($user->full_name ?: $user->firstname ?: 'User'),
                url: $url,
                minutes: (int) config('auth.passwords.users.expire', 60),
            ));
        } catch (Throwable $e) {
            Log::error('Mobile: password reset email could not be sent', ['user_id' => $user->id, 'error' => $e->getMessage()]);
        }
    }

    private function channelOff(string $channel): ?JsonResponse
    {
        if (! isset(OtpService::CHANNELS[$channel])) {
            return $this->fail('Unknown OTP channel.', 404, 'http_404');
        }
        if (! OtpService::enabled($channel)) {
            return $this->fail(ucfirst($channel).' OTP verification is switched off.', 404, 'otp_disabled');
        }

        return null;
    }

    private function identifier(Request $request, string $channel, bool $mustBeNew): string
    {
        if ($channel === 'email') {
            $data = $request->validate([
                'email' => array_filter(['required', 'email:rfc', 'max:255', $mustBeNew ? 'unique:users,email' : null]),
            ], [
                'email.required' => 'Please enter your email address.',
                'email.email' => 'Please enter a valid email address.',
                'email.unique' => 'This email address is already registered.',
            ]);

            return Str::lower(trim($data['email']));
        }

        $data = $request->validate([
            'mobile' => array_filter(['required', 'regex:/^[6-9][0-9]{9}$/', $mustBeNew ? 'unique:users,mobile' : null]),
        ], [
            'mobile.required' => 'Please enter your mobile number.',
            'mobile.regex' => 'Please enter a valid 10-digit Indian mobile number.',
            'mobile.unique' => 'This mobile number is already registered.',
        ]);

        return trim($data['mobile']);
    }

    private function otpResult(array $r): JsonResponse
    {
        return $r['ok'] ? $this->ok($r['data'], $r['message']) : $this->fail($r['message'], $r['status'], $r['code'], $r['errors'] ?: null);
    }
}
