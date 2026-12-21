<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class SetArtistPasswordMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(public readonly string $token) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: 'Set your '.config('portal.name').' password');
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(
            view: 'emails.password-setup',
            // Next.js page /set-password (Api\V1\PasswordSetupController)
            with: ['url' => rtrim((string) config('app.frontend_url'), '/').'/set-password?token='.urlencode($this->token)]
        );
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return ['account_setup_link', [
            'Set Password Link' => rtrim((string) config('app.frontend_url'), '/') . '/set-password?token=' . urlencode($this->token),
        ]];
    }
}
