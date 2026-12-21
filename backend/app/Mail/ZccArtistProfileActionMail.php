<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To ZCC Nodal Officers (role 8): an artist submitted a profile update / corrected application. */
class ZccArtistProfileActionMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $officerName,
        public readonly ?string $registrationId,
        public readonly string $artistName,
        public readonly string $registrationTypeLabel,
        public readonly string $actionLabel,
        public readonly string $statusLabel,
        public readonly int $revisionNumber,
        public readonly string $actionDate,
        public readonly string $reviewUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: config('portal.name').' - '.$this->actionLabel.' ('.($this->registrationId ?: $this->artistName).')');
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.zcc-artist-profile-action');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return [$this->actionLabel === 'Rejected application corrected and resubmitted' ? 'zcc_profile_resubmitted' : 'zcc_update_request', [
            'Recipient Name' => $this->officerName,
            'Registration ID' => $this->registrationId ?: $this->artistName,
            'Artist Name' => $this->artistName,
            'Review Link' => $this->reviewUrl,
        ]];
    }
}
