<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the account holder: account suspended / reinstated / revoked / restored. */
class AccountStatusMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $name,
        public readonly ?string $registrationId,
        public readonly string $change,          // suspended | reinstated | revoked | restored
        public readonly ?string $reason,
        public readonly ?string $until,
        public readonly string $loginUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: 'Account '.ucfirst($this->change).' – '.config('portal.name'));
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.account-status');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return ['account_' . $this->change, [
            'Recipient Name' => $this->name,
            'Registration ID' => $this->registrationId,
            'Reason' => $this->reason ?: 'Not specified',
            'Until' => $this->until ? \Illuminate\Support\Carbon::parse($this->until)->format('d M Y') : 'further notice',
            'Login Link' => $this->loginUrl,
        ]];
    }
}
