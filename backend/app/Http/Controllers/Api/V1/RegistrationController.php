<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Public helpers for the Next.js registration form (no login, no session).
 *
 *   GET  /registration/options                organisation types, policy version, OTP switches
 *   POST /registration/otp/{channel}/send     { email } | { mobile }        -> OTP sent
 *   POST /registration/otp/{channel}/verify   { email|mobile, otp }         -> { otp_token }
 *        channel = email | mobile
 *
 * Each channel is switched on/off in backend/.env (config/otp.php). OTP rules
 * and tokens: App\Services\OtpService (shared with posting an opportunity).
 * A verified OTP is exchanged for a single-use `otp_token` (30 min) that
 * AuthController::register redeems via consumeToken().
 */
class RegistrationController extends Controller
{
    use ApiResponse;

    /**
     * Organisation / Institute types (Artist / Group registration). Hotels,
     * event organisers and corporates register as Engagement Partners
     * (EngagementPartnerProfile::TYPES); existing records keep their value.
     */
    public const ORGANISATION_TYPES = [
        'School',
        'College / University',
        'Central Government Ministry / Department',
        'State Government Department / Office',
        'Other Government Institution',
        'Other Private Organisation / Institution',
        'Cultural Institution',
    ];

    private const PURPOSE = OtpService::PURPOSE_REGISTRATION;

    public function __construct(private readonly OtpService $otp) {}

    public function options(): JsonResponse
    {
        return $this->success([
            'organisation_types' => self::ORGANISATION_TYPES,
            'partner_types'      => \App\Models\EngagementPartnerProfile::TYPES,
            // Location (same lists as My Profile / Organisation Profile).
            'states'             => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
            'districts'          => DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
                ->orderBy('d.DistrictName')->get(['d.id', 's.id as state_id', 'd.DistrictName as name']),
            'policy_version'     => (string) config('app.policy_version'),
            'email_otp_enabled'  => self::enabled('email'),
            'mobile_otp_enabled' => self::enabled('mobile'),
            'otp_minutes'        => config('portal.otp.minutes'),
            'resend_seconds'     => config('portal.otp.resend_seconds'),
        ]);
    }

    public static function enabled(string $channel): bool
    {
        return OtpService::enabled($channel);
    }

    public function sendOtp(Request $request, string $channel): JsonResponse
    {
        $this->channel($channel);
        $value = $this->validateIdentifier($request, $channel, true);

        return $this->respond($this->otp->send($channel, $value, self::PURPOSE));
    }

    public function verifyOtp(Request $request, string $channel): JsonResponse
    {
        $this->channel($channel);
        $value = $this->validateIdentifier($request, $channel, false);
        $data = $request->validate(['otp' => ['required', 'digits:6']], [
            'otp.required' => 'Please enter the 6-digit OTP.',
            'otp.digits'   => 'The OTP must be 6 digits.',
        ]);

        return $this->respond($this->otp->verify($channel, $value, $data['otp'], self::PURPOSE));
    }

    /** True once for a valid token issued for this email / mobile; the token is then spent. */
    public static function consumeToken(string $channel, ?string $token, string $value): bool
    {
        return app(OtpService::class)->consume($channel, $token, $value, self::PURPOSE);
    }

    // ---------------------------------------------------------------------

    private function respond(array $r): JsonResponse
    {
        return $r['ok']
            ? $this->success($r['data'], $r['message'])
            : $this->error($r['message'], $r['status'], $r['code'], $r['errors'] ?: null);
    }

    private function channel(string $channel): void
    {
        abort_unless(isset(OtpService::CHANNELS[$channel]), 404, 'Unknown OTP channel.');
        abort_unless(self::enabled($channel), 404, ucfirst($channel).' OTP verification is switched off.');
    }

    /** Validates and normalises the email / mobile. New registrations only when sending. */
    private function validateIdentifier(Request $request, string $channel, bool $mustBeNew): string
    {
        if ($channel === 'email') {
            $data = $request->validate([
                'email' => array_filter(['required', 'email:rfc', 'max:255', $mustBeNew ? 'unique:users,email' : null]),
            ], [
                'email.required' => 'Please enter your email address.',
                'email.email'    => 'Please enter a valid email address.',
                'email.unique'   => 'This email address is already registered.',
            ]);

            return Str::lower(trim($data['email']));
        }

        $data = $request->validate([
            'mobile' => array_filter(['required', 'regex:/^[6-9][0-9]{9}$/', $mustBeNew ? 'unique:users,mobile' : null]),
        ], [
            'mobile.required' => 'Please enter your mobile number.',
            'mobile.regex'    => 'Please enter a valid 10-digit Indian mobile number.',
            'mobile.unique'   => 'This mobile number is already registered.',
        ]);

        return trim($data['mobile']);
    }
}
