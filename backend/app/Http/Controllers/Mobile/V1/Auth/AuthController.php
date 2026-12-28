<?php

namespace App\Http\Controllers\Mobile\V1\Auth;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Http\Controllers\Mobile\V1\Common\MenuController;
use App\Models\ArtistProfileRevision;
use App\Models\LoginHistory;
use App\Models\User;
use App\Services\TwoFactorService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Tymon\JWTAuth\Exceptions\JWTException;
use Tymon\JWTAuth\Exceptions\TokenExpiredException;

/**
 * Mobile sign-in, session and account entry points.
 *
 *   GET  captcha                       image + single-use key
 *   POST auth/login                    { login, password, captcha, captcha_key, device_name? }
 *   POST auth/refresh                  (Bearer, may be expired) new token
 *   GET  auth/me                       user + menu
 *   POST auth/logout                   revokes the token
 *   PUT  auth/password                 change own password
 *
 * Tokens come from the same JWT guard (`api`) as the web, so the existing
 * `jwt` middleware and module permissions apply unchanged. The CAPTCHA is the
 * mobile one (MobileCaptcha). Sign-up and password recovery: SignUpController.
 */
class AuthController extends MobileController
{
    public function captcha(): JsonResponse
    {
        return $this->ok(MobileCaptcha::issue())->header('Cache-Control', 'no-store');
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:255'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ] + MobileCaptcha::rules(), [
            'login.required' => 'Please enter your registered mobile number or email.',
            'password.required' => 'Please enter your password.',
        ] + MobileCaptcha::messages());

        $login = trim($data['login']);
        $isEmail = filter_var($login, FILTER_VALIDATE_EMAIL) !== false;

        // Groups owned by an Individual Artist are reached only through the owner's login.
        $query = User::with('role')->whereNull('owner_user_id');
        $isEmail
            ? $query->where('email', mb_strtolower($login)) // DPDP: matched through users.email_hash
            : $query->where('mobile', $login);

        $matches = $query->limit(2)->get();
        if (! $isEmail && $matches->count() > 1) {
            return $this->fail('This mobile number is linked to more than one account. Please sign in with your email.', 422, 'ambiguous_login');
        }

        $user = $matches->first();
        if (! $user || ! $user->verifyPassword($data['password'])) {
            return $this->fail('Invalid credentials. Please try again.', 401, 'invalid_credentials');
        }
        if ($reason = $user->accountBlockReason()) {
            return $this->fail($reason, 403, 'account_blocked');
        }
        if (self::appFor((int) $user->role_id) === 'unsupported') {
            return $this->fail('Your account type is not available in the mobile app. Please use the '.config('portal.name').' web portal.', 403, 'role_unsupported');
        }

        // Two-step login (MOBILE_2FA_ENABLED + the role's switch, as the web):
        // no token yet, the app shows the OTP step (auth/login/two-factor).
        if (self::twoFactorRequired($user)) {
            $result = app(TwoFactorService::class)->challenge($user);
            if (! $result['ok']) {
                return $this->fail($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
            }

            return $this->ok(['two_factor' => $result['data']], $result['message']);
        }

        return $this->completeLogin($request, $user, $data['device_name'] ?? null);
    }

    /** Second step of a two-step login: { challenge, otp, device_name? } -> token + user. */
    public function twoFactorVerify(Request $request): JsonResponse
    {
        $data = $request->validate([
            'challenge' => ['required', 'string', 'max:128'],
            'otp' => ['required', 'digits:6'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ], [
            'otp.required' => 'Please enter the verification code.',
            'otp.digits' => 'The verification code has 6 digits.',
        ]);

        $result = app(TwoFactorService::class)->verifyChallenge($data['challenge'], $data['otp']);
        if (! $result['ok']) {
            return $this->fail($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
        }

        return $this->completeLogin($request, $result['user'], $data['device_name'] ?? null);
    }

    /** Send the login verification code again: { challenge }. */
    public function twoFactorResend(Request $request): JsonResponse
    {
        $data = $request->validate(['challenge' => ['required', 'string', 'max:128']]);

        $result = app(TwoFactorService::class)->resendChallenge($data['challenge']);
        if (! $result['ok']) {
            return $this->fail($result['message'], $result['status'], $result['code'], $result['errors'] ?: null);
        }

        return $this->ok($result['data'], $result['message']);
    }

    /** Off unless MOBILE_2FA_ENABLED=true (config/mobile.php); then the web rule applies. */
    public static function twoFactorRequired(User $user): bool
    {
        return (bool) config('mobile.two_factor_enabled', false) && TwoFactorService::requiredFor($user);
    }

    private function completeLogin(Request $request, User $user, ?string $device): JsonResponse
    {
        $token = auth('api')->login($user);
        $user->forceFill(['last_login_at' => now()])->save();
        $this->recordLogin($request, $user, $device);

        return $this->tokenResponse($token, $user, 'Logged in successfully.');
    }

    public function refresh(): JsonResponse
    {
        $guard = auth('api');
        try {
            $token = $guard->refresh();
        } catch (TokenExpiredException) {
            return $this->fail('Your session has expired. Please log in again.', 401, 'refresh_expired');
        } catch (JWTException) {
            return $this->fail('Invalid authentication token.', 401, 'token_invalid');
        }

        $user = $guard->setToken($token)->user();
        if (! $user) {
            return $this->fail('User no longer exists.', 401, 'token_invalid');
        }
        $user->load('role');
        if ($reason = $user->accountBlockReason()) {
            $guard->setToken($token)->invalidate(true);

            return $this->fail($reason, 403, 'account_blocked');
        }

        return $this->tokenResponse($token, $user, 'Token refreshed.');
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->loadMissing('role');

        return $this->ok([
            'user' => self::userPayload($user),
            'menu' => MenuController::menuFor($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $userId = $request->user()?->id;
        try {
            auth('api')->logout(true);
        } catch (JWTException) {
            // already invalid
        }
        if ($userId) {
            LoginHistory::where('user_id', $userId)->whereNull('logged_out_at')->latest('id')->limit(1)
                ->update(['logged_out_at' => now()]);
        }

        return $this->ok(null, 'Logged out successfully.');
    }

    public function password(Request $request): JsonResponse
    {
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'max:72', 'confirmed', 'different:current_password',
                \Illuminate\Validation\Rules\Password::min(8)->letters()->numbers()],
        ], ['password.different' => 'Your new password must be different from your current password.']);

        $user = User::query()->findOrFail($request->user()->id);
        if (! $user->verifyPassword($data['current_password'])) {
            return $this->fail('The current password is incorrect.', 422, 'validation_error', [
                'current_password' => ['The current password is incorrect.'],
            ]);
        }
        $user->password = Hash::make($data['password']);
        $user->save();

        // "Password changed" email + SMS (Administration -> Email & SMS Templates).
        \App\Services\MessageTemplateService::later(fn ($t) => $t->passwordChanged($user));

        return $this->ok(null, 'Your password has been changed successfully.');
    }

    // ---------------------------------------------------------------------

    private function tokenResponse(string $token, User $user, string $message): JsonResponse
    {
        return $this->ok([
            'access_token' => $token,
            'token_type' => 'bearer',
            'expires_in' => (int) config('jwt.ttl') * 60,
            'refresh_ttl' => (int) config('jwt.refresh_ttl') * 60,
            'user' => self::userPayload($user),
            'menu' => MenuController::menuFor($user),
        ], $message);
    }

    public static function userPayload(User $user): array
    {
        $roleId = (int) $user->role_id;
        $artist = in_array($roleId, self::ARTIST_ROLES, true);

        return [
            'id' => $user->id,
            'regno' => $user->regno,
            'name' => $user->full_name ?: trim(($user->firstname ?? '').' '.($user->lastname ?? '')),
            'account_name' => $user->account_name,
            'email' => $user->email,
            'mobile' => $user->mobile,
            'role' => ['id' => $roleId, 'name' => $user->role?->name],
            'app' => self::appFor($roleId),
            'verified_status' => $user->verified_status === null ? null : (int) $user->verified_status,
            'profile_completed' => (bool) $user->profile_completed,
            'profile_pending' => $artist && ! $user->profile_completed
                && ArtistProfileRevision::query()->where('user_id', $user->id)->where('status', ArtistProfileRevision::STATUS_SUBMITTED)->exists(),
            'last_login_at' => optional($user->last_login_at)->toIso8601String(),
            // Suspended: signed in read-only; the console shows this notice.
            'account_status'    => \App\Support\AccountStatus::effective($user),
            'account_notice'    => \App\Support\AccountStatus::suspendedNotice($user),
        ];
    }

    private function recordLogin(Request $request, User $user, ?string $device): void
    {
        try {
            $agent = (string) $request->userAgent();
            LoginHistory::create([
                'user_id' => $user->id,
                'regno' => $user->regno,
                'ip_address' => $request->ip(),
                'user_agent' => $agent,
                'device' => $device ? mb_substr($device, 0, 100) : 'Mobile app',
                'browser' => 'OHP Mobile App',
                'platform' => match (true) {
                    stripos($agent, 'android') !== false => 'Android',
                    stripos($agent, 'ios') !== false || stripos($agent, 'iphone') !== false => 'iOS',
                    default => 'Mobile',
                },
                'is_success' => true,
                'logged_in_at' => now(),
            ]);
        } catch (\Throwable $e) {
            Log::error('Mobile login history error: '.$e->getMessage());
        }
    }
}
