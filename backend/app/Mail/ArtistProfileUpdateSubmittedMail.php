<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use DateTimeInterface;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the artist: a profile update / corrected application was received and awaits ZCC review. */
class ArtistProfileUpdateSubmittedMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $artistName,
        public readonly ?string $registrationId,
        public readonly int $revisionNumber,
        public readonly string $actionLabel,
        public readonly string $statusLabel,
        public readonly string $dashboardUrl,
        public readonly ?DateTimeInterface $submittedAt = null,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: config('portal.name').' - Submission Received: '.$this->actionLabel);
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.artist-profile-update-submitted');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        $user = $this->registrationId ? \App\Models\User::query()->where('regno', $this->registrationId)->first() : null;

        return [$this->actionLabel === 'Rejected application corrected and resubmitted' ? 'profile_resubmitted' : 'update_request_submitted', [
            'Recipient Name' => $this->artistName,
            'Registration ID' => $this->registrationId,
            'ZCC Name' => ($user ? \App\Support\ZccScope::nameFor($user) : null) ?: 'your Zonal Cultural Centre',
            'Login Link' => $this->dashboardUrl,
        ]];
    }
}
