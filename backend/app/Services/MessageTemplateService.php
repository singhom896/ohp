<?php

namespace App\Services;

use App\Mail\TemplateMail;
use App\Models\MessageTemplate;
use App\Models\User;
use App\Support\EmailHtml;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Schema;
use Throwable;

/**
 * Sends the Email & SMS templates the Super Admin manages (message_templates).
 *
 *   $templates->sendEmail($user->email, 'password_changed', ['Recipient Name' => 'Asha', 'Date' => ...]);
 *   $templates->sendSms($user->mobile, 'password_changed', [...]);
 *
 * Values are keyed by the placeholder name without brackets. A switched-off
 * template is not sent. Never throws: failures are logged and reported as false.
 */
class MessageTemplateService
{
    /**
     * SMS the portal sends today ("code"). Every email template is sent (the
     * list holds only the emails the portal sends); the other SMS are kept for
     * the approved register and marked "Not connected yet" on the admin page.
     */
    public const CONNECTED_SMS = [
        'mobile_otp', 'event_contact_mobile_otp', 'registration_success', 'password_reset_success', 'password_changed',
        'profile_approved', 'profile_returned', 'booking_confirmed', 'opportunity_invitation',
    ];

    /** OTP purpose (OtpService / TwoFactorService) => email template code. */
    public const OTP_EMAIL = [
        'registration' => 'registration_email_otp',
        'opportunity_verification' => 'event_contact_email_otp',
        'login' => 'login_otp',
        'two_step_login' => 'login_otp',
    ];
    public const OTP_SMS = [
        'registration' => 'mobile_otp',
        'forgot_password' => 'password_reset_otp',
        'opportunity_verification' => 'event_contact_mobile_otp',
    ];

    /** Registration success email per role. */
    private const REGISTRATION_EMAIL = [
        5 => 'registration_success_individual',
        6 => 'registration_success_group',
        7 => 'registration_success_organisation',
        11 => 'registration_success_partner',
    ];

    /** @var array<string, MessageTemplate|false> per-request cache */
    private array $cache = [];

    public function __construct(private readonly SmsService $sms) {}

    public static function isConnected(string $channel, string $code): bool
    {
        return $channel === 'email' || in_array($code, self::CONNECTED_SMS, true);
    }

    /** True when the template exists and the Super Admin has switched it off. */
    public function isSwitchedOff(string $channel, string $code): bool
    {
        $this->active($channel, $code);
        $t = $this->cache["{$channel}:{$code}"] ?? false;

        return $t && ! $t->active && ! $t->locked;
    }

    /** The template, or null when it is missing or switched off. */
    public function active(string $channel, string $code): ?MessageTemplate
    {
        $key = "{$channel}:{$code}";
        if (! array_key_exists($key, $this->cache)) {
            try {
                $this->cache[$key] = Schema::hasTable('message_templates')
                    ? (MessageTemplate::query()->where('channel', $channel)->where('code', $code)->first() ?? false)
                    : false;
            } catch (Throwable) {
                $this->cache[$key] = false;
            }
        }
        $t = $this->cache[$key];

        return $t && ($t->active || $t->locked) ? $t : null;
    }

    /**
     * Subject and body with the values filled in, or null when the template is
     * missing or switched off.
     *
     * @return array{subject: string, html: string, text: string}|null
     */
    public function renderEmail(string $code, array $values, ?MessageTemplate $template = null): ?array
    {
        $t = $template ?? $this->active('email', $code);
        if (! $t) {
            return null;
        }

        $html = self::toHtml((string) $t->body, $values);

        return [
            'subject' => self::fill((string) $t->subject, $values),
            'html' => $html,
            'text' => EmailHtml::toText($html),
        ];
    }

    public function renderSms(string $code, array $values, ?MessageTemplate $template = null): ?string
    {
        $t = $template ?? $this->active('sms', $code);

        return $t ? self::fill((string) $t->body, $values) : null;
    }

    public function sendEmail(?string $to, string $code, array $values, ?MessageTemplate $template = null): bool
    {
        if (! $to || ! EmailService::enabled()) {
            return false;
        }
        $mail = $this->renderEmail($code, $values, $template);
        if (! $mail) {
            return false;
        }
        try {
            Mail::to($to)->send(new TemplateMail($mail['subject'], $mail['html'], $mail['text']));

            return true;
        } catch (Throwable $e) {
            Log::error('Template email failed', ['code' => $code, 'error' => $e->getMessage()]);

            return false;
        }
    }

    public function sendSms(?string $mobile, string $code, array $values, ?MessageTemplate $template = null): bool
    {
        $t = $template ?? $this->active('sms', $code);
        if (! $mobile || ! $t) {
            return false;
        }

        return $this->sms->send($mobile, self::fill((string) $t->body, $values), $t->dlt_template_id ?: null);
    }

    // ---- Events the portal sends -----------------------------------------

    /** Registration successful: email + SMS to the new account. */
    public function registered(User $user): void
    {
        $values = self::userValues($user);
        if ($code = self::REGISTRATION_EMAIL[(int) $user->role_id] ?? null) {
            $this->sendEmail($user->email, $code, $values);
        }
        $this->sendSms($user->mobile, 'registration_success', $values);
    }

    /** Password reset through the "forgot password" link. */
    public function passwordReset(User $user): void
    {
        $values = self::userValues($user);
        $this->sendEmail($user->email, 'password_reset_success', $values);
        $this->sendSms($user->mobile, 'password_reset_success', $values);
    }

    /** Password changed from Change Password (signed in). */
    public function passwordChanged(User $user): void
    {
        $values = self::userValues($user);
        $this->sendEmail($user->email, 'password_changed', $values);
        $this->sendSms($user->mobile, 'password_changed', $values);
    }

    /** Run after the response is sent, so the user does not wait for the mail server. */
    public static function later(\Closure $send): void
    {
        app()->terminating(function () use ($send) {
            try {
                $send(app(self::class));
            } catch (Throwable $e) {
                Log::error('Template notification failed', ['error' => $e->getMessage()]);
            }
        });
    }

    // ---- Helpers ---------------------------------------------------------

    /** @return array<string, string> */
    public static function userValues(User $user): array
    {
        $now = now();

        return [
            'Recipient Name' => trim((string) ($user->full_name ?: trim("{$user->firstname} {$user->lastname}"))) ?: 'User',
            'Registration ID' => (string) $user->regno,
            'Date' => $now->format('d M Y'),
            'Time' => $now->format('h:i A'),
        ];
    }

    /** Placeholders ([Name]) used in a text. @return list<string> */
    public static function placeholdersIn(string $text): array
    {
        preg_match_all('/\[([^\[\]]{1,40})\]/', $text, $m);

        return array_values(array_unique($m[1]));
    }

    /** Replace [Placeholder] with its value; unknown placeholders become empty. */
    public static function fill(string $text, array $values): string
    {
        return preg_replace_callback('/\[([^\[\]]{1,40})\]/', fn ($m) => (string) ($values[$m[1]] ?? ''), $text);
    }

    /**
     * Email body (CKEditor HTML, sanitised) with the values filled in: values are
     * escaped, link values become links, the OTP is highlighted, and paragraphs
     * get inline spacing for email clients.
     */
    public static function toHtml(string $body, array $values): string
    {
        $html = EmailHtml::clean(EmailHtml::isHtml($body) ? $body : EmailHtml::fromText($body));
        $html = preg_replace_callback('/\[([^\[\]]{1,40})\]/', function ($m) use ($values) {
            $raw = (string) ($values[$m[1]] ?? '');
            $v = e($raw);
            if ($m[1] === 'OTP' && $v !== '') {
                return '<strong style="font-size:20px;letter-spacing:4px;color:#7c1d3e;">' . $v . '</strong>';
            }
            if (preg_match('~^https?://\S+$~', $raw)) {
                return '<a href="' . $v . '" style="color:#7c1d3e;">' . $v . '</a>';
            }

            return $v;
        }, $html);

        return preg_replace('#<p(?![^>]*style=)>#i', '<p style="margin:0 0 14px;">', $html);
    }

    /** Values for Preview and Send test. @return array<string, string> */
    public static function sampleValues(): array
    {
        $site = rtrim((string) config('app.frontend_url'), '/') ?: 'https://ohp.culture.gov.in';

        return [
            'Recipient Name' => 'Asha Verma', 'OTP' => '482915', 'Validity' => (string) config('portal.otp.minutes', 10),
            'Registration ID' => 'OHP2026000123', 'ZCC Name' => 'North Zone Cultural Centre, Patiala',
            'Date' => now()->addDays(7)->format('d M Y'), 'Time' => '06:30 PM', 'Centre Name' => 'NZCC Auditorium, Patiala',
            'Event Name' => 'Winter Folk Festival', 'Event ID' => 'EVT2026000045', 'Response Deadline' => now()->addDays(3)->format('d M Y'),
            'Booking ID' => 'BKG2026000078', 'Venue' => 'Kalakshetra Hall, New Delhi', 'Workshop Name' => 'Kathak Basics Workshop',
            'Workshop ID' => 'WS2026000012', 'Pending Count' => '12', 'Count' => '5', 'Ticket ID' => 'TKT2026000031',
            'URL' => $site, 'Portal URL' => $site, 'Confirmation Link' => $site . '/newsletter/verify', 'Unsubscribe Link' => $site . '/newsletter/unsubscribe',
        ];
    }
}
