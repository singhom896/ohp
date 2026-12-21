<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

/**
 * Default Email and SMS templates (Opportunity_Hub_Email_and_SMS_Templates.pdf,
 * limited to the emails the portal actually sends, plus the portal emails the
 * register did not list). Super Admin edits them under Administration ->
 * Email & SMS Templates and can restore these texts any time.
 *
 * Placeholders are written in square brackets, e.g. [Recipient Name], [OTP].
 * Each row: [sr_no, code, module, title/subject, body, receiver, proposed, locked, extra placeholders].
 * locked = needed for sign-up / login: cannot be switched off.
 * Email bodies are plain text here (blank line = new paragraph) and stored as HTML.
 */
final class MessageTemplateDefaults
{
    private const SIGN = "\n\nRegards,\nOpportunity Hub Team\nMinistry of Culture, Government of India";
    private const SMS_SIGN = ' Team OHP - Ministry of Culture';
    private const ARTISTS = 'Artist / Group Leader / Organisation';

    /** @return list<array<string, mixed>> rows ready for message_templates (email body still plain text) */
    public static function all(): array
    {
        // Sr. No. runs 1, 2, 3 ... in list order within each channel.
        $rows = [];
        $sr = 0;
        foreach (self::email() as $r) {
            [, $code, $module, $subject, $body, $receiver, $proposed, $locked] = $r;
            $rows[] = [
                'channel' => 'email', 'code' => $code, 'sr_no' => ++$sr, 'module_name' => $module,
                'title' => preg_replace('/^Opportunity Hub \| /', '', $subject), 'subject' => $subject,
                'body' => $body . self::SIGN, 'receiver' => $receiver, 'proposed' => $proposed, 'locked' => $locked,
                'extra' => $r[8] ?? [],
            ];
        }
        $sr = 0;
        foreach (self::sms() as $r) {
            [, $code, $module, $title, $body, $receiver, $proposed, $locked] = $r;
            $rows[] = [
                'channel' => 'sms', 'code' => $code, 'sr_no' => ++$sr, 'module_name' => $module,
                'title' => $title, 'subject' => null,
                'body' => $body . self::SMS_SIGN, 'receiver' => $receiver, 'proposed' => $proposed, 'locked' => $locked,
                'extra' => $r[8] ?? [],
            ];
        }

        return $rows;
    }

    /** Placeholders a row may use: those in its default text plus its extra ones. @return list<string> */
    public static function placeholders(array $row): array
    {
        preg_match_all('/\[([^\[\]]{1,40})\]/', ($row['subject'] ?? '') . ' ' . $row['body'], $m);

        return array_values(array_unique(array_merge($m[1], $row['extra'] ?? [])));
    }

    /**
     * Bring message_templates in line with this list: add new templates, update
     * the default text (and the live text when the Super Admin has not edited it),
     * remove templates no longer in the list.
     */
    public static function sync(): void
    {
        $now = now();
        $keep = [];
        foreach (self::all() as $row) {
            $keep[] = $row['channel'] . ':' . $row['code'];
            $body = $row['channel'] === 'email' ? EmailHtml::fromText($row['body']) : $row['body'];
            $meta = [
                'sr_no' => $row['sr_no'], 'module_name' => $row['module_name'], 'title' => $row['title'], 'receiver' => $row['receiver'],
                'proposed' => $row['proposed'], 'locked' => $row['locked'], 'placeholders' => json_encode(self::placeholders($row)),
                'default_subject' => $row['subject'], 'default_body' => $body, 'updated_at' => $now,
            ];
            $existing = DB::table('message_templates')->where('channel', $row['channel'])->where('code', $row['code'])->first();
            if (! $existing) {
                DB::table('message_templates')->insert($meta + [
                    'channel' => $row['channel'], 'code' => $row['code'], 'subject' => $row['subject'], 'body' => $body,
                    'active' => true, 'created_at' => $now,
                ]);
                continue;
            }
            $untouched = $existing->body === $existing->default_body && $existing->subject === $existing->default_subject;
            DB::table('message_templates')->where('id', $existing->id)->update($meta
                + ($untouched ? ['subject' => $row['subject'], 'body' => $body] : [])
                + ($row['locked'] ? ['active' => true] : []));
        }

        foreach (DB::table('message_templates')->get(['id', 'channel', 'code']) as $t) {
            if (! in_array($t->channel . ':' . $t->code, $keep, true)) {
                DB::table('message_templates')->where('id', $t->id)->delete();
            }
        }
    }

    private static function email(): array
    {
        $a = self::ARTISTS;
        $login = ['Login Link'];

        return [
            // ---- Registration and login ----------------------------------------
            [1, 'registration_email_otp', 'Registration', 'Opportunity Hub | Verify your email address',
                "Dear User,\n\nYour email verification code for Opportunity Hub registration is [OTP]. This code is valid for [Validity] minutes.\nPlease do not share this code. If you did not request it, ignore this email.",
                'Applicant', false, true],
            [2, 'registration_success_individual', 'Registration', 'Opportunity Hub | Individual artist registration successful',
                "Dear [Recipient Name],\n\nThank you for registering on Opportunity Hub. Your Registration ID is [Registration ID].\nPlease log in to complete or review your profile. Registration does not guarantee profile approval or performance opportunities.",
                'Individual Artist', false, false, $login],
            [3, 'registration_success_group', 'Registration', 'Opportunity Hub | Artist group registration successful',
                "Dear [Recipient Name],\n\nYour artist group has been registered on Opportunity Hub. Registration ID: [Registration ID].\nKindly log in to review the group profile and complete the required details.",
                'Group Leader', false, false, $login],
            [4, 'registration_success_organisation', 'Registration', 'Opportunity Hub | Organisation registration successful',
                "Dear [Recipient Name],\n\nYour organisation account has been created on Opportunity Hub. Registration ID: [Registration ID].\nKindly log in to complete or review your organisation profile.",
                'Organisation / Institute', false, false, $login],
            [5, 'registration_success_partner', 'Registration', 'Opportunity Hub | Engagement Partner registration successful',
                "Dear [Recipient Name],\n\nYour Engagement Partner account has been created successfully. Registration ID: [Registration ID].\nYou may log in to explore artist profiles and post performance opportunities.",
                'Engagement Partner', false, false, $login],
            [null, 'account_setup_link', 'Registration', 'Opportunity Hub | Set your password',
                "Dear User,\n\nAn Opportunity Hub account has been created for you. Use this link to set your password and activate your account:\n[Set Password Link]\nThe link is valid for 24 hours. If you did not expect this email, you can ignore it.",
                'Artist registered by an official / bulk import', false, true],
            [null, 'login_otp', 'Login / Forgot Password', 'Opportunity Hub | Login verification code',
                "Dear [Recipient Name],\n\nYour Opportunity Hub login verification code is [OTP]. It is valid for [Validity] minutes.\nDo not share this code. If you did not try to log in, please change your password.",
                'Registered User (2-step login)', false, true],
            [null, 'password_reset_link', 'Login / Forgot Password', 'Opportunity Hub | Reset your password',
                "Dear [Recipient Name],\n\nWe received a request to reset your Opportunity Hub password. Use this link to set a new password:\n[Reset Link]\nThe link is valid for [Validity] minutes. If you did not request a reset, ignore this email.",
                'Registered User', false, true],
            [7, 'password_reset_success', 'Login / Forgot Password', 'Opportunity Hub | Password reset successful',
                "Dear [Recipient Name],\n\nYour Opportunity Hub password has been reset successfully.\nIf you did not make this change, please contact portal support immediately.",
                'Registered User', false, false, $login],
            [8, 'password_changed', 'Account Management', 'Opportunity Hub | Password changed',
                "Dear [Recipient Name],\n\nYour account password was changed on [Date] at [Time].\nIf you did not authorise this change, please contact portal support immediately.",
                'Registered User', false, false],

            // ---- Account status (Super Admin / ZCC) -----------------------------
            [null, 'account_suspended', 'Account Management', 'Opportunity Hub | Account suspended',
                "Dear [Recipient Name],\n\nYour Opportunity Hub account [Registration ID] has been suspended until [Until].\nReason: [Reason]\nFor clarification, please contact portal support.",
                'Account holder', false, false],
            [null, 'account_reinstated', 'Account Management', 'Opportunity Hub | Account reinstated',
                "Dear [Recipient Name],\n\nThe suspension of your Opportunity Hub account [Registration ID] has been lifted. You can log in again: [Login Link]\nRemarks: [Reason]",
                'Account holder', false, false],
            [null, 'account_revoked', 'Account Management', 'Opportunity Hub | Account revoked',
                "Dear [Recipient Name],\n\nYour Opportunity Hub account [Registration ID] has been revoked.\nReason: [Reason]\nFor clarification, please contact portal support.",
                'Account holder', false, false],
            [null, 'account_restored', 'Account Management', 'Opportunity Hub | Account restored',
                "Dear [Recipient Name],\n\nYour Opportunity Hub account [Registration ID] has been restored. You can log in again: [Login Link]\nRemarks: [Reason]",
                'Account holder', false, false],

            // ---- Artist verification ---------------------------------------------
            [13, 'profile_approved', 'Artist Verification', 'Opportunity Hub | Artist profile approved',
                "Dear [Recipient Name],\n\nYour profile [Registration ID] has been approved by the authorised ZCC.\nYou may log in to view your verified profile and explore relevant opportunities. Approval does not guarantee a booking or financial benefit.",
                $a, false, false, ['Remarks', 'Login Link']],
            [14, 'profile_not_approved', 'Artist Verification', 'Opportunity Hub | Artist profile not approved',
                "Dear [Recipient Name],\n\nYour profile [Registration ID] has not been approved following review.\nRemarks: [Remarks]\nKindly log in to My Application to view the decision, correct the details and resubmit. For clarification, please contact portal support.",
                $a, false, false, $login],
            [15, 'profile_corrections_required', 'Artist Verification', 'Opportunity Hub | Corrections required in your profile',
                "Dear [Recipient Name],\n\nYour profile update request for [Registration ID] requires certain corrections.\nRemarks: [Remarks]\nKindly log in to My Application, review the remarks and resubmit the updated profile for verification.",
                $a, false, false, $login],
            [16, 'profile_resubmitted', 'My Application', 'Opportunity Hub | Artist profile resubmitted',
                "Dear [Recipient Name],\n\nYour updated profile [Registration ID] has been resubmitted to [ZCC Name] for review.\nYou may track the status on your dashboard.",
                $a, false, false, $login],
            [18, 'update_request_submitted', 'Update Requests', 'Opportunity Hub | Profile update request submitted',
                "Dear [Recipient Name],\n\nYour profile update request for [Registration ID] has been submitted to [ZCC Name] for review.\nKindly track the request status through your dashboard.",
                $a, false, false, $login],
            [19, 'update_request_approved', 'Update Requests', 'Opportunity Hub | Profile update request approved',
                "Dear [Recipient Name],\n\nYour profile update request for [Registration ID] has been approved.\nPlease log in to view your updated profile.",
                $a, false, false, ['Remarks', 'Login Link']],
            [64, 'zcc_profile_resubmitted', 'Artist Management', 'Opportunity Hub | Artist profile resubmitted for review',
                "Respected Sir/Madam,\n\nArtist profile [Registration ID] ([Artist Name]) has been resubmitted to your ZCC for verification.\nKindly review the updated application through the authorised dashboard: [Review Link]",
                'Authorised ZCC Official', false, false],
            [65, 'zcc_update_request', 'Update Requests', 'Opportunity Hub | Artist profile update request awaiting review',
                "Respected Sir/Madam,\n\nA profile update request for [Registration ID] ([Artist Name]) is awaiting review.\nKindly log in to the authorised ZCC dashboard to review the details and take appropriate action: [Review Link]",
                'Authorised ZCC Official', false, false],

            // ---- Performance assessment -----------------------------------------
            [25, 'assessment_invitation', 'Performance Assessment', 'Opportunity Hub | Invitation for performance assessment',
                "Dear [Recipient Name],\n\nYou are invited by your ZCC for a performance assessment ([Mode]).\nDate and time: [Date], [Time]\nVenue / meeting link: [Venue]\nInstructions: [Instructions]\nPlease log in for reporting instructions and required documents.",
                $a, false, false, ['Registration ID', 'Login Link']],
            [27, 'assessment_rescheduled', 'Performance Assessment', 'Opportunity Hub | Performance assessment rescheduled',
                "Dear [Recipient Name],\n\nYour performance assessment has been rescheduled to [Date] at [Time].\nVenue / meeting link: [Venue]\nKindly log in to review the revised venue and instructions.",
                $a, false, false, ['Registration ID', 'Mode', 'Instructions', 'Login Link']],
            [28, 'assessment_cancelled', 'Performance Assessment', 'Opportunity Hub | Performance assessment cancelled',
                "Dear [Recipient Name],\n\nYour scheduled performance assessment on [Date] has been cancelled.\nReason: [Reason]\nKindly check the portal for further instructions from the respective ZCC.",
                $a, false, false, ['Registration ID', 'Time', 'Login Link']],

            // ---- Opportunities and bookings ---------------------------------------
            [29, 'event_contact_email_otp', 'Post an Opportunity', 'Opportunity Hub | Verify event contact email',
                "Dear [Recipient Name],\n\nYour verification code for the event contact email on Opportunity Hub is [OTP]. It is valid for [Validity] minutes.\nPlease do not share this code. If you did not request it, ignore this email.",
                'Designated event contact', false, true],
            [31, 'new_opportunity_match', 'Find Opportunities', 'Opportunity Hub | New performance opportunity',
                "Dear [Recipient Name],\n\nA new performance opportunity matching your selected art form and location preferences is available.\nEvent: [Event Name]\nEvent ID: [Event ID]\nEvent date: [Date]\nVenue: [Venue]\nLast date to respond: [Response Deadline]\nKindly log in to review the details and respond if interested: [View Link]",
                $a, false, false, ['Organiser']],
            [32, 'opportunity_invitation', 'Find Opportunities', 'Opportunity Hub | Invitation to a performance opportunity',
                "Dear [Recipient Name],\n\nYou have received an invitation from [Organiser] for [Event Name] (Event ID: [Event ID]).\nEvent date: [Date]\nVenue: [Venue]\nMessage: [Message]\nKindly log in to review the requirements and respond by [Response Deadline]: [View Link]",
                $a, false, false],
            [33, 'artist_response_received', 'My Opportunities', 'Opportunity Hub | Artist response received',
                "Dear [Recipient Name],\n\n[Artist Name] has responded to your opportunity [Event Name] ([Event ID]).\nResponse: [Response]\nNote: [Message]\nKindly log in to review the response and coordinate with the artist if suitable: [View Link]",
                'Engagement Partner', false, false, ['Date']],
            [46, 'booking_confirmed', 'Booking Management', 'Opportunity Hub | Booking confirmed',
                "Dear [Recipient Name],\n\nYour booking for [Event Name] is confirmed.\nEvent ID: [Event ID]\nDate and time: [Date]\nVenue: [Venue]\nPlease log in to review the confirmed details and coordinate the arrangements: [View Link]\n\nOpportunity Hub facilitates engagement only. Payment, travel, accommodation and performance arrangements are to be agreed directly between the parties, subject to applicable law.",
                'Artist', false, false, ['Organiser', 'Remarks']],
            [48, 'booking_cancelled', 'Booking Management', 'Opportunity Hub | Booking cancelled',
                "Dear [Recipient Name],\n\nYour booking for [Event Name] (Event ID: [Event ID]) has been cancelled.\nRemarks: [Remarks]\nPlease log in to review the current status. Any mutually agreed arrangements should be addressed directly between the parties.",
                'Artist', false, false, ['Date', 'Venue', 'Organiser', 'View Link']],

            // ---- Newsletter ---------------------------------------------------------
            [67, 'alerts_confirm_subscription', 'Newsletter', 'Opportunity Hub | Confirm your email subscription',
                "Dear Subscriber,\n\nThank you for subscribing to Opportunity Hub updates.\nPlease confirm your subscription using this link: [Confirmation Link]\nThe link is valid for [Validity] hours. If you did not request these updates, no action is required.",
                'Email Subscriber', false, false],
            [68, 'alerts_subscription_confirmed', 'Newsletter', 'Opportunity Hub | Subscription confirmed',
                "Dear Subscriber,\n\nYour subscription to Opportunity Hub updates has been confirmed.\nYou will receive updates about upcoming events. To stop receiving these updates, use [Unsubscribe Link].",
                'Email Subscriber', false, false],
            [null, 'newsletter_upcoming_event', 'Newsletter', 'Opportunity Hub | Upcoming event: [Event Name]',
                "Dear Subscriber,\n\nA new event is coming up on Opportunity Hub.\nEvent: [Event Name]\nDate: [Date]\nVenue: [Venue]\n[Description]\nView the details: [View Link]\nTo stop receiving these updates, use [Unsubscribe Link].",
                'Email Subscriber', false, false],
        ];
    }

    private static function sms(): array
    {
        return [
            [1, 'mobile_otp', 'Registration', 'Mobile Verification OTP',
                'Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP.', 'All Users', false, true, ['Validity']],
            [2, 'registration_success', 'Registration', 'Registration Successful (Artist / Group Leader / Organisation / Engagement Partner)',
                'Your registration on the Opportunity Hub digital platform is successful. Your Registration ID is [Registration ID]. Please log in to complete your profile and access the available services.',
                'Artist / Group Leader / Organisation / Engagement Partner', false, false, ['Recipient Name']],
            [3, 'password_reset_otp', 'Login', 'Forgot Password OTP',
                'Your OTP to reset your Opportunity Hub password is [OTP]. Do not share this OTP with anyone.', 'All Users', false, true, ['Validity']],
            [4, 'password_reset_success', 'Login', 'Password Reset Successful',
                'Your Opportunity Hub password has been reset successfully.', 'All Users', false, false, ['Recipient Name']],
            [5, 'password_changed', 'Login', 'Password Changed',
                'Your Opportunity Hub password was changed on [Date] at [Time]. If you did not do this, please contact portal support.', 'All Users', false, false, ['Recipient Name']],
            [6, 'profile_submitted', 'Artist Profile', 'Profile Submitted',
                'Your profile [Registration ID] has been submitted to the [ZCC Name] for verification on Opportunity Hub.', 'Artist', false, false],
            [7, 'profile_approved', 'Artist Verification', 'Profile Approved',
                'Your profile [Registration ID] has been verified on Opportunity Hub. Log in to explore performance opportunities.', 'Artist', false, false, ['Recipient Name']],
            [8, 'profile_returned', 'Artist Verification', 'Profile Returned',
                'Your profile [Registration ID] has been returned to you for modification. Log in to review.', 'Artist', false, false, ['Recipient Name']],
            [9, 'profile_locked', 'Profile Management', 'Profile Locked',
                'Sorry, you have not passed the performance test. Please try again after 6 months.', 'Artist', true, false],
            [10, 'profile_lock_ended', 'Profile Management', 'Profile Locking Period Completed',
                'Your profile is active for resubmission / updates. Please log in to resubmit.', 'Artist', true, false],
            [11, 'assessment_invitation', 'Performance Assessment', 'Call for Performance Assessment',
                'You are invited for a performance assessment by your ZCC on [Date], [Time] at [Venue]. Log in to Opportunity Hub for details.', 'Artist', true, false],
            [12, 'assessment_rescheduled', 'Performance Assessment', 'Assessment Rescheduled',
                'Your performance assessment has been rescheduled to [Date]. Log in to Opportunity Hub for details.', 'Artist (sent when the ZCC reschedules)', true, false],
            [13, 'event_contact_mobile_otp', 'Post an Opportunity', 'Event Contact Verification OTP',
                'Your OTP for mobile number verification on Opportunity Hub is [OTP]. Please verify by entering this OTP.', 'Engagement Partner', false, true, ['Validity']],
            [null, 'opportunity_invitation', 'Engagement Requests', 'Engagement Request to an Artist',
                '[Organiser] has sent you an engagement request for "[Event Name]" on [Date]. Please accept or decline: [View Link]', 'Invited Artist', false, false],
            [14, 'booking_interest_summary', 'Engagement Requests', 'Artists Interested (daily summary)',
                'A total of [Count] artist(s)/group(s) have shown interest in your event against your booking ID [Booking ID]. Please sign in to see details.',
                'Engagement Partner (one message, 1 day before)', false, false],
            [15, 'booking_confirmed', 'Booking Management', 'Booking Confirmed',
                'Your booking for [Event Name] ([Event ID]) is confirmed for [Date]. Log in to Opportunity Hub for performance details.',
                'Artist', false, false, ['Recipient Name']],
        ];
    }
}
