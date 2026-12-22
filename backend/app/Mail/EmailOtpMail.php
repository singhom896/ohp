<?php

namespace App\Mail;

use App\Models\User;
use App\Services\MessageTemplateService;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * OTP email. For registration, forgot password, email change and the event
 * contact email the text comes from Administration -> Email & SMS Templates
 * (MessageTemplateService::OTP_EMAIL); the built-in emails.otp view is used
 * for the other purposes, or when that template is missing.
 */
class EmailOtpMail extends Mailable
{
    use Queueable, SerializesModels;

    /** @var array{subject: string, html: string, text: string}|false|null */
    private array|false|null $template = null;

    public function __construct(
        public readonly string $otp,
        public readonly string $purpose,
        public readonly int $validityMinutes = 10
    ) {}

    public function envelope(): Envelope
    {
        if ($t = $this->template()) {
            return new Envelope(subject: $t['subject']);
        }

        $subject = match ($this->purposeName()) {
            'registration' => config('portal.name').' - Email Verification OTP',
            'login' => config('portal.name').' - Login OTP',
            'forgot_password' => config('portal.name').' - Password Reset OTP',
            'email_change' => config('portal.name').' - Email Change Verification OTP',
            'opportunity_verification' => config('portal.name').' - Verify Contact Email for Your Opportunity',
            'two_step_login' => config('portal.name').' - Login Verification Code',
            'account_deletion' => config('portal.name').' - Account Deletion Request OTP',
            default => config('portal.name').' - Email Verification',
        };

        return new Envelope(subject: $subject);
    }

    public function content(): Content
    {
        if ($t = $this->template()) {
            return new Content(
                view: 'emails.template',
                text: 'emails.template-text',
                with: ['bodyHtml' => $t['html'], 'bodyText' => $t['text'], 'mailSubject' => $t['subject']],
            );
        }

        return new Content(
            view: 'emails.otp',
            with: [
                'otp' => $this->otp,
                'purpose' => $this->purposeName(),
                'validityMinutes' => $this->validityMinutes,
            ]
        );
    }

    /** @return array{subject: string, html: string, text: string}|null */
    private function template(): ?array
    {
        if ($this->template === null) {
            $code = MessageTemplateService::OTP_EMAIL[$this->purposeName()] ?? null;
            $this->template = $code
                ? (app(MessageTemplateService::class)->renderEmail($code, [
                    'OTP' => $this->otp,
                    'Validity' => (string) $this->validityMinutes,
                    'Recipient Name' => $this->recipientName(),
                ]) ?? false)
                : false;
        }

        return $this->template ?: null;
    }

    /** Name of the account that owns the address ("User" for a new address). */
    private function recipientName(): string
    {
        $email = $this->to[0]['address'] ?? null;
        if (! $email || $this->purposeName() === 'registration') {
            return 'User';
        }
        $user = User::query()->where('email', mb_strtolower(trim($email)))->first(); // DPDP: via users.email_hash

        return $user ? (MessageTemplateService::userValues($user)['Recipient Name']) : 'User';
    }

    /** Purpose without a per-user suffix ("two_step_login:42" -> "two_step_login"; TwoFactorService). */
    private function purposeName(): string
    {
        return explode(':', $this->purpose, 2)[0];
    }
}
