<?php

namespace App\Services;

use App\Models\BookingRequirement as Requirement;
use Illuminate\Http\Request;

/**
 * Posting an event: the contact email and mobile shown to artists must be
 * OTP-verified (each channel when switched on in config/otp.php) when
 *  - a new or draft opportunity is published, or
 *  - a published one changes its contact email / mobile (that channel only).
 * Saving a draft needs no OTP, but a contact verified before saving the draft
 * is remembered ({field}_verified_at), so publishing that draft later needs
 * no new OTP while the email / mobile are unchanged. Tokens are checked first
 * and spent only when every required one is valid.
 *
 * Shared by the web (Api\V1\Partner\RequirementController) and the mobile API.
 */
class OpportunityContactVerifier
{
    public function __construct(private readonly OtpService $otp) {}

    /**
     * Returns the validation errors (field => [message]) or null when OK;
     * $verified gets the {field}_verified_at values to store after saving.
     */
    public function verify(Request $request, $partner, ?Requirement $r, array $data, bool $publish, ?array &$verified = null): ?array
    {
        $verified = [];
        $publishing = $publish && (! $r || $r->status === Requirement::STATUS_DRAFT);
        $live = $r && in_array($r->status, [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED], true);
        $scope = (string) $partner->id;
        $errors = [];
        $tokens = [];

        foreach (['email' => 'contact_email', 'mobile' => 'contact_mobile'] as $channel => $field) {
            if (! OtpService::enabled($channel)) {
                continue;
            }
            $changed = ! $r || OtpService::normalise($channel, (string) $r->{$field}) !== OtpService::normalise($channel, (string) ($data[$field] ?? ''));
            // Already verified for this exact value (e.g. before the draft was saved).
            $stored = ! $changed && $r->{"{$field}_verified_at"};
            $token = $request->input("{$field}_otp_token");
            $tokenOk = $token && $this->otp->check($channel, $token, (string) $data[$field], OtpService::PURPOSE_OPPORTUNITY, $scope);

            if (($publishing || ($live && $changed)) && ! $stored && ! $tokenOk) {
                $errors["{$field}_otp"] = [$channel === 'email'
                    ? 'Please verify the contact email with the OTP before publishing.'
                    : 'Please verify the contact mobile number with the OTP before publishing.'];
            }
            if ($tokenOk) {
                $tokens[$channel] = [$field, $token];
                $verified["{$field}_verified_at"] = now();
            } elseif (! $stored) {
                $verified["{$field}_verified_at"] = null; // new / changed value, not verified yet
            }
        }
        if ($errors) {
            return $errors;
        }
        foreach ($tokens as $channel => [$field, $token]) {
            $this->otp->consume($channel, $token, (string) $data[$field], OtpService::PURPOSE_OPPORTUNITY, $scope);
        }

        return null;
    }

    /** Stores which contacts are OTP-verified, so a verified draft can be published without a new OTP. */
    public function remember(Requirement $r, ?array $verified): void
    {
        if ($verified) {
            $r->forceFill($verified)->save();
        }
    }
}
