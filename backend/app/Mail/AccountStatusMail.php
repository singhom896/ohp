<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the account holder: account suspended / reinstated / revoked / restored. */
class AccountStatusMail extends Mailable
{
    use Queueable, SerializesModels;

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
        return new Envelope(subject: 'Account '.ucfirst($this->change).' – '.config('portal.name'));
    }

    public function content(): Content
    {
        return new Content(view: 'emails.account-status');
    }
}
