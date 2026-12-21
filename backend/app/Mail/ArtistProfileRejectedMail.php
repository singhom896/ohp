<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use DateTimeInterface;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the artist: profile update (or corrected application, $initial) rejected with remarks. */
class ArtistProfileRejectedMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $artistName,
        public readonly ?string $registrationId,
        public readonly string $remarks,
        public readonly bool $initial,
        public readonly string $loginUrl,
        public readonly ?DateTimeInterface $decidedAt = null,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: 'Update Required – '.config('portal.name').' Profile');
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.artist-profile-rejected');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return [$this->initial ? 'profile_not_approved' : 'profile_corrections_required', [
            'Recipient Name' => $this->artistName,
            'Registration ID' => $this->registrationId,
            'Remarks' => $this->remarks ?: 'None',
            'Login Link' => $this->loginUrl,
        ]];
    }
}
