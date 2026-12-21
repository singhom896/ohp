<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** Password reset link for the Next.js website (PasswordResetController). */
class ResetPasswordLinkMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $name,
        public readonly string $url,
        public readonly int $minutes = 60,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: config('portal.name').' - Reset your password');
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.reset-password-link');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return ['password_reset_link', [
            'Recipient Name' => $this->name ?: 'User',
            'Reset Link' => $this->url,
            'Validity' => (string) $this->minutes,
        ]];
    }
}
