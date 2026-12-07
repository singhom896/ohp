<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;

/**
 * Two-step login (2FA) by OTP to the user's registered email or mobile.
 * Applies to users whose role has it on (roles.two_factor_login, switched in
 * Administration -> Role), while TWO_FACTOR_LOGIN_ENABLED=true (config/otp.php).
 *
 * Password + captcha OK -> challenge() stores a random challenge id (cache,
 * 10 min) and sends an OTP; the frontend shows the OTP step and calls
 * verifyChallenge() with the id + code to get the JWT.
 *
 * The OTP itself (6 digits, 10 min, 5 attempts, 60 s resend cooldown) is
 * OtpService's; the purpose is per user because mobile numbers are not unique.
 * Unlike registration, a code is never returned to the browser when delivery
 * is switched off - except in APP_ENV=local, for testing.
 *
 * Methods return ['ok' => true, ...] or OtpService-style failures
 * ['ok' => false, 'status', 'code', 'message', 'errors'].
 */
class TwoFactorService
{
    public const CHANNELS = ['email', 'mobile'];

    public const CHALLENGE_MINUTES = 10;

    /** OTP sends per login challenge (first send included). */
    public const MAX_SENDS = 5;

    public function __construct(private readonly OtpService $otp) {}

    /** Master switch (TWO_FACTOR_LOGIN_ENABLED); false = no OTP step for anyone. */
    public static function enabled(): bool
    {
        return (bool) config('otp.two_factor_login.enabled', true);
    }

    /** Whether this user's login needs the OTP step: master switch + roles.two_factor_login. */
    public static function requiredFor(User $user): bool
    {
        return self::enabled() && (bool) $user->loadMissing('role')->role?->two_factor_login;
    }

    public function challenge(User $user): array
    {
        $channel = $this->loginChannel($user);
        if (! $channel) {
            return $this->fail('We could not send your login verification code. Please contact the administrator.', 503, 'two_factor_unavailable');
        }

        $id = Str::random(64);
        $sent = $this->send($user, $channel, ['user_id' => $user->id, 'channel' => $channel, 'sends' => 0], $id);
        if (! $sent['ok']) {
            return $sent;
        }

        return ['ok' => true, 'data' => ['challenge' => $id] + $sent['data'], 'message' => $sent['message']];
    }

    public function resendChallenge(string $id): array
    {
        [$state, $user] = $this->load($id);
        if (! $user) {
            return $this->expired();
        }
        if ($state['sends'] >= self::MAX_SENDS) {
            return $this->fail('Too many codes requested. Please log in again.', 429, 'two_factor_limit');
        }

        return $this->send($user, $state['channel'], $state, $id);
    }

    /** ['ok' => true, 'user' => User] once the code is right; the challenge is then spent. */
    public function verifyChallenge(string $id, string $code): array
    {
        [$state, $user] = $this->load($id);
        if (! $user) {
            return $this->expired();
        }

        $channel = $state['channel'];
        $value = self::destination($user, $channel);
        $result = $this->otp->verify($channel, $value, $code, self::purpose($user));
        if (! $result['ok']) {
            return $result;
        }

        // The OTP row and its follow-up token are not needed: spend both now.
        $this->otp->consume($channel, $result['data']['otp_token'], $value, self::purpose($user));
        Cache::forget(self::cacheKey($id));

        return ['ok' => true, 'user' => $user];
    }

    // ---------------------------------------------------------------------

    public static function destination(User $user, string $channel): string
    {
        return trim((string) ($channel === 'email' ? $user->email : $user->mobile));
    }

    public static function mask(string $channel, string $value): string
    {
        if ($channel === 'mobile') {
            return str_repeat('•', max(0, strlen($value) - 4)).substr($value, -4);
        }
        [$local, $domain] = array_pad(explode('@', $value, 2), 2, '');
        $keep = mb_substr($local, 0, min(2, max(1, mb_strlen($local) - 1)));

        return $keep.str_repeat('•', max(1, mb_strlen($local) - mb_strlen($keep))).'@'.$domain;
    }

    /** Configured channel first, the other one if it cannot be delivered to this user. */
    private function loginChannel(User $user): ?string
    {
        $first = in_array(config('otp.two_factor_login.channel'), self::CHANNELS, true) ? config('otp.two_factor_login.channel') : 'email';
        foreach (array_unique([$first, ...self::CHANNELS]) as $channel) {
            if (self::destination($user, $channel) !== '' && (OtpService::deliverable($channel) || app()->isLocal())) {
                return $channel;
            }
        }

        return null;
    }

    private function send(User $user, string $channel, array $state, string $id): array
    {
        $value = self::destination($user, $channel);
        $result = $this->otp->send($channel, $value, self::purpose($user));
        if (! $result['ok']) {
            return $result;
        }

        $state['sends']++;
        Cache::put(self::cacheKey($id), $state, now()->addMinutes(self::CHALLENGE_MINUTES));

        $data = [
            'channel'      => $channel,
            'destination'  => self::mask($channel, $value),
            'expires_in'   => $result['data']['expires_in'],
            'resend_after' => $result['data']['resend_after'],
        ];
        if (app()->isLocal() && isset($result['data']['debug_otp'])) {
            $data['debug_otp'] = $result['data']['debug_otp'];
        }
        $where = $channel === 'email' ? 'email address' : 'mobile number';

        return ['ok' => true, 'data' => $data, 'message' => "A verification code has been sent to your {$where} {$data['destination']}."];
    }

    /** @return array{0: array|null, 1: User|null} */
    private function load(string $id): array
    {
        $state = $id !== '' ? Cache::get(self::cacheKey($id)) : null;
        $user = is_array($state) ? User::with('role')->find($state['user_id']) : null;

        // Account blocked meanwhile: start again (the password step reports why).
        if (! $user || $user->accountBlockReason()) {
            return [null, null];
        }

        return [$state, $user];
    }

    /** Per user (mobile is not unique in users); also the mail subject / text (EmailOtpMail). */
    private static function purpose(User $user): string
    {
        return 'two_step_login:'.$user->id;
    }

    private static function cacheKey(string $id): string
    {
        return '2fa-challenge:'.hash('sha256', $id);
    }

    private function expired(): array
    {
        return $this->fail('Your verification step has expired. Please log in again.', 410, 'two_factor_expired');
    }

    private function fail(string $message, int $status, string $code, array $errors = []): array
    {
        return ['ok' => false, 'status' => $status, 'code' => $code, 'message' => $message, 'errors' => $errors];
    }
}
