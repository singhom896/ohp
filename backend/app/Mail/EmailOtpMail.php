<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class EmailOtpMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly string $otp,
        public readonly string $purpose,
        public readonly int $validityMinutes = 10
    ) {}

    public function envelope(): Envelope
    {
        $subject = match ($this->purposeName()) {
            'registration' => config('portal.name').' - Email Verification OTP',
            'login' => config('portal.name').' - Login OTP',
            'forgot_password' => config('portal.name').' - Password Reset OTP',
            'email_change' => config('portal.name').' - Email Change Verification OTP',
            'opportunity_verification' => config('portal.name').' - Verify Contact Email for Your Opportunity',
            'two_step_login' => config('portal.name').' - Login Verification Code',            default => config('portal.name').' - Email Verification',
        };

        return new Envelope(subject: $subject);
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.otp',
            with: [
                'otp' => $this->otp,
                'purpose' => $this->purposeName(),
                'validityMinutes' => $this->validityMinutes,
            ]
        );
    }

    /** Purpose without a per-user suffix ("two_step_login:42" -> "two_step_login"; TwoFactorService). */
    private function purposeName(): string
    {
        return explode(':', $this->purpose, 2)[0];
    }
}
