<?php

namespace App\Services;

use App\Mail\EmailOtpMail;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;

/**
 * Email / mobile OTP verification shared by every flow (registration, posting
 * an opportunity, ...). Rows live in email_otps / mobile_otps keyed by
 * (identifier, purpose). 6 digits, 10 min, 20 s resend cooldown (OTP_RESEND_SECONDS), 5 attempts.
 *
 * The API has no session, so a verified OTP is exchanged for a single-use
 * token (30 min) that the final form submit redeems with consume(). $scope
 * binds a token to one account (e.g. the partner's user id) when the flow is
 * signed in; registration uses no scope.
 *
 * Each channel is switched on/off in backend/.env (config/otp.php).
 *
 * send() / verify() return ['ok' => true, 'data' => [...], 'message' => ...] or
 * ['ok' => false, 'status' => int, 'code' => string, 'message' => ..., 'errors' => [...]].
 */
class OtpService
{
    public const PURPOSE_REGISTRATION = EmailOtpService::PURPOSE_REGISTRATION;
    public const PURPOSE_OPPORTUNITY = 'opportunity_verification';

    /** channel => [table, identifier column, config switch] */
    public const CHANNELS = [
        'email'  => ['email_otps', 'email', 'otp.email_enabled'],
        'mobile' => ['mobile_otps', 'mobile', 'otp.mobile_enabled'],
    ];

    public static function enabled(string $channel): bool
    {
        return isset(self::CHANNELS[$channel]) && (bool) config(self::CHANNELS[$channel][2]);
    }

    /** Whether the OTP can actually be delivered (EMAIL_ENABLED / MOBILE_SMS_ENABLED). */
    public static function deliverable(string $channel): bool
    {
        return $channel === 'email' ? EmailService::enabled() : SmsService::enabled();
    }

    public static function normalise(string $channel, string $value): string
    {
        return $channel === 'email' ? Str::lower(trim($value)) : trim($value);
    }

    public function send(string $channel, string $value, string $purpose): array
    {
        [$table, $column] = self::CHANNELS[$channel];
        $value = self::normalise($channel, $value);

        $existing = DB::table($table)->where($column, $value)->where('purpose', $purpose)->first();
        if ($existing && $existing->last_sent_at) {
            $passed = Carbon::parse($existing->last_sent_at)->diffInSeconds(now());
            if ($passed < config('portal.otp.resend_seconds')) {
                $wait = (int) ceil(config('portal.otp.resend_seconds') - $passed);

                return $this->fail("Please wait {$wait} seconds before requesting another OTP.", 429, 'otp_cooldown', ['retry_after' => [$wait]]);
            }
        }

        $otp = (string) random_int(100000, 999999);
        DB::table($table)->updateOrInsert(
            [$column => $value, 'purpose' => $purpose],
            [
                'otp_hash'     => Hash::make($otp),
                'attempts'     => 0,
                'expires_at'   => now()->addMinutes(config('portal.otp.minutes')),
                'last_sent_at' => now(),
                'verified_at'  => null,
                'created_at'   => $existing->created_at ?? now(),
                'updated_at'   => now(),
            ]
        );

        $data = ['expires_in' => config('portal.otp.minutes') * 60, 'resend_after' => config('portal.otp.resend_seconds')];
        $where = $channel === 'email' ? 'email address' : 'mobile number';

        // Delivery switched off (EMAIL_ENABLED / MOBILE_SMS_ENABLED = false):
        // the OTP step still runs, but nothing is sent - the code is returned
        // and shown on the form so it can still be verified, with no error.
        if (! self::deliverable($channel)) {
            $data['debug_otp'] = $otp;

            return ['ok' => true, 'data' => $data, 'message' => "OTP generated (sending to your {$where} is switched off)."];
        }

        $sent = $channel === 'email' ? $this->mail($value, $otp, $purpose) : $this->sms($value, $otp, $purpose);

        // Local development only: return the code so forms can be tested
        // without a mailbox / SMS gateway.
        if (app()->isLocal()) {
            $data['debug_otp'] = $otp;
        } elseif (! $sent) {
            DB::table($table)->where($column, $value)->where('purpose', $purpose)->delete();

            return $this->fail('Unable to send the OTP right now. Please try again later.', 503, 'otp_send_failed');
        }

        return ['ok' => true, 'data' => $data, 'message' => "OTP has been sent to your {$where}."];
    }

    public function verify(string $channel, string $value, string $otp, string $purpose, string $scope = ''): array
    {
        [$table, $column] = self::CHANNELS[$channel];
        $value = self::normalise($channel, $value);
        $bad = fn (string $m, int $status = 422) => $this->fail($m, $status, 'otp_invalid', ['otp' => [$m]]);

        $record = DB::table($table)->where($column, $value)->where('purpose', $purpose)->first();
        if (! $record) {
            return $bad('OTP not found. Please request a new OTP.');
        }
        if (Carbon::parse($record->expires_at)->isPast()) {
            DB::table($table)->where('id', $record->id)->delete();

            return $bad('OTP has expired. Please request a new OTP.');
        }
        if ((int) $record->attempts >= config('portal.otp.max_attempts')) {
            return $bad('Maximum OTP attempts reached. Please request a new OTP.', 429);
        }
        if (! Hash::check($otp, $record->otp_hash)) {
            $attempts = (int) $record->attempts + 1;
            DB::table($table)->where('id', $record->id)->update(['attempts' => $attempts, 'updated_at' => now()]);

            return $bad('Invalid OTP. '.max(0, config('portal.otp.max_attempts') - $attempts).' attempt(s) remaining.');
        }

        DB::table($table)->where('id', $record->id)->update(['verified_at' => now(), 'updated_at' => now()]);

        $token = Str::random(64);
        Cache::put(self::cacheKey($channel, $purpose, $scope, $token), $value, now()->addMinutes(config('portal.otp.token_minutes')));
        $what = $channel === 'email' ? 'Email' : 'Mobile number';

        return ['ok' => true, 'data' => ['otp_token' => $token, $column => $value], 'message' => "{$what} verified successfully."];
    }

    /** Whether the token is valid for this value (and scope), without spending it. */
    public function check(string $channel, ?string $token, string $value, string $purpose, string $scope = ''): bool
    {
        return $token && isset(self::CHANNELS[$channel])
            && Cache::get(self::cacheKey($channel, $purpose, $scope, $token)) === self::normalise($channel, $value);
    }

    /** True once for a valid token issued for this value (and scope); the token is then spent. */
    public function consume(string $channel, ?string $token, string $value, string $purpose, string $scope = ''): bool
    {
        if (! $token || ! isset(self::CHANNELS[$channel])) {
            return false;
        }
        [$table, $column] = self::CHANNELS[$channel];
        $value = self::normalise($channel, $value);
        $key = self::cacheKey($channel, $purpose, $scope, $token);
        if (Cache::get($key) !== $value) {
            return false;
        }
        Cache::forget($key);
        DB::table($table)->where($column, $value)->where('purpose', $purpose)->delete();

        return true;
    }

    // ---------------------------------------------------------------------

    private function fail(string $message, int $status, string $code, array $errors = []): array
    {
        return ['ok' => false, 'status' => $status, 'code' => $code, 'message' => $message, 'errors' => $errors];
    }

    private function mail(string $email, string $otp, string $purpose): bool
    {
        if (! EmailService::enabled() || ! config('mail_notifications.otp', true)) {
            return false;
        }
        try {
            Mail::to($email)->send(new EmailOtpMail($otp, $purpose, config('portal.otp.minutes')));

            return true;
        } catch (\Throwable $e) {
            Log::error('OTP email failed', ['email' => $email, 'purpose' => $purpose, 'error' => $e->getMessage()]);

            return false;
        }
    }

    private function sms(string $mobile, string $otp, string $purpose): bool
    {
        // Administration -> Email & SMS Templates; SMS_OTP_TEMPLATE in .env when there is none.
        $templates = app(MessageTemplateService::class);
        $code = MessageTemplateService::OTP_SMS[explode(':', $purpose, 2)[0]] ?? 'mobile_otp';
        if ($template = $templates->active('sms', $code)) {
            return $templates->sendSms($mobile, $code, ['OTP' => $otp, 'Validity' => (string) config('portal.otp.minutes')], $template);
        }
        $message = strtr((string) config('otp.sms.template'), ['{otp}' => $otp, '{minutes}' => (string) config('portal.otp.minutes')]);

        return app(SmsService::class)->send($mobile, $message);
    }

    private static function cacheKey(string $channel, string $purpose, string $scope, string $token): string
    {
        // Registration keeps its original key so tokens issued before a deploy stay valid.
        $prefix = $purpose === self::PURPOSE_REGISTRATION && $scope === '' ? 'reg-otp-token' : "otp-token:{$purpose}:{$scope}";

        return "{$prefix}:{$channel}:".hash('sha256', $token);
    }
}
