<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\DataRequestService;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

/**
 * Public "Delete Account" page (Next.js /delete-account, linked from the Site Map):
 * the DPDP Act 2023 right to erasure for someone who cannot or does not want to
 * sign in. It files the same erasure request as Privacy & Data Settings; the
 * Admin / ZCC Nodal Officer processes it in Data Requests.
 *
 *   POST /public/delete-account/otp   { identifier, captcha, captcha_key }    OTP to the registered email / mobile
 *   POST /public/delete-account       { identifier, otp, reason?, confirm }   files the request
 *
 * The OTP step answers the same whether or not the email / mobile is registered,
 * so the page cannot be used to find out who has an account.
 */
class AccountDeletionController extends Controller
{
    use ApiResponse;

    public const PURPOSE = 'account_deletion';

    /** Accounts of the public website: artists (individual, group, institution) and engagement partners. */
    private const ROLES = [5, 6, 7, 11];

    private const GENERIC_SENT = 'If an account is registered with these details, an OTP has been sent to it.';

    public function __construct(
        private readonly OtpService $otp,
        private readonly DataRequestService $requests,
    ) {}

    public function sendOtp(Request $request): JsonResponse
    {
        $request->validate(['identifier' => ['required', 'string', 'max:255']] + CaptchaController::rules(),
            ['identifier.required' => 'Please enter your registered email address or mobile number.'] + CaptchaController::messages());
        [$channel, $value] = $this->identify((string) $request->input('identifier'));

        $data = [
            'channel'      => $channel,
            'expires_in'   => (int) config('portal.otp.minutes') * 60,
            'resend_after' => (int) config('portal.otp.resend_seconds'),
        ];
        if (! $this->findUser($channel, $value)) {
            return $this->success($data, self::GENERIC_SENT);
        }

        // With delivery switched off OtpService returns the code to show on the form;
        // that must never let a stranger confirm a deletion request on a live server.
        if (! OtpService::deliverable($channel) && ! app()->isLocal()) {
            $where = $channel === 'email' ? 'Email' : 'SMS';

            return $this->error("{$where} OTP cannot be sent right now. Please try the other option or contact the helpdesk.", 503, 'otp_unavailable');
        }

        $r = $this->otp->send($channel, $value, self::PURPOSE);
        if (! $r['ok']) {
            return $this->error($r['message'], $r['status'], $r['code'], $r['errors'] ?: null);
        }
        if (app()->isLocal() && isset($r['data']['debug_otp'])) {
            $data['debug_otp'] = $r['data']['debug_otp'];
        }

        return $this->success($data, self::GENERIC_SENT);
    }

    public function submit(Request $request): JsonResponse
    {
        $data = $request->validate([
            'identifier' => ['required', 'string', 'max:255'],
            'otp'        => ['required', 'digits:6'],
            'reason'     => ['nullable', 'string', 'max:1000'],
            'confirm'    => ['accepted'],
        ], [
            'identifier.required' => 'Please enter your registered email address or mobile number.',
            'otp.required'        => 'Please enter the 6-digit OTP.',
            'otp.digits'          => 'The OTP must be 6 digits.',
            'confirm.accepted'    => 'Please confirm that you have read the retention notice.',
        ]);
        [$channel, $value] = $this->identify($data['identifier']);

        // An unregistered email / mobile never got an OTP, so it fails here like a wrong code.
        $r = $this->otp->verify($channel, $value, $data['otp'], self::PURPOSE);
        if (! $r['ok']) {
            return $this->error($r['message'], $r['status'], $r['code'], $r['errors'] ?: null);
        }
        $this->otp->consume($channel, $r['data']['otp_token'], $value, self::PURPOSE);

        $user = $this->findUser($channel, $value);
        if (! $user) {
            return $this->error('OTP not found. Please request a new OTP.', 422, 'otp_invalid', ['otp' => ['OTP not found. Please request a new OTP.']]);
        }
        if ($this->requests->hasOpen($user->id, 'erasure')) {
            return $this->error('An account deletion request for this account is already being processed. You will be informed of the outcome.', 409, 'request_open');
        }

        $how = $channel === 'email' ? 'email' : 'mobile';
        $reason = trim((string) ($data['reason'] ?? ''));
        $details = "Requested from the public Delete Account page (verified by {$how} OTP).".($reason !== '' ? "\nReason: {$reason}" : '');
        $id = $this->requests->create($user, 'erasure', null, $details, $request);

        return $this->success(['request_id' => $id],
            "Your account deletion request has been submitted (request #{$id}). The officer responsible for your account will process it and you will be informed of the outcome.", 201);
    }

    /** [channel, normalised value] for an email address or a 10-digit Indian mobile number. */
    private function identify(string $input): array
    {
        $input = trim($input);
        if (str_contains($input, '@')) {
            if (! filter_var($input, FILTER_VALIDATE_EMAIL)) {
                throw ValidationException::withMessages(['identifier' => 'Please enter a valid email address.']);
            }

            return ['email', OtpService::normalise('email', $input)];
        }

        $digits = preg_replace('/\D+/', '', $input);
        if (strlen($digits) === 12 && str_starts_with($digits, '91')) {
            $digits = substr($digits, 2);
        } elseif (strlen($digits) === 11 && str_starts_with($digits, '0')) {
            $digits = substr($digits, 1);
        }
        if (! preg_match('/^[6-9][0-9]{9}$/', $digits)) {
            throw ValidationException::withMessages(['identifier' => 'Please enter a valid email address or 10-digit mobile number.']);
        }

        return ['mobile', $digits];
    }

    private function findUser(string $channel, string $value): ?User
    {
        // DPDP: email / mobile are matched through their hash columns by the encrypted connection.
        return User::query()->where($channel, $value)->whereIn('role_id', self::ROLES)->orderBy('id')->first();
    }
}
