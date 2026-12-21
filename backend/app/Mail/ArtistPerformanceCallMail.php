<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the artist: called for a performance (physical / online), rescheduled or cancelled. */
class ArtistPerformanceCallMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $artistName,
        public readonly ?string $registrationId,
        public readonly string $event, // scheduled | rescheduled | cancelled
        public readonly string $mode,  // physical | online
        public readonly ?string $scheduledAt,
        public readonly ?string $venue,
        public readonly ?string $meetingLink,
        public readonly ?string $instructions,
        public readonly ?string $reason,
        public readonly string $loginUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: config('portal.name').' - '.match ($this->event) {
            'rescheduled' => 'Performance Rescheduled',
            'cancelled' => 'Performance Cancelled',
            default => 'Invitation for Performance',
        });
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.artist-performance-call');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        [$date, $time] = self::splitDateTime($this->scheduledAt);

        return [match ($this->event) {
            'rescheduled' => 'assessment_rescheduled',
            'cancelled' => 'assessment_cancelled',
            default => 'assessment_invitation',
        }, [
            'Recipient Name' => $this->artistName,
            'Registration ID' => $this->registrationId,
            'Mode' => $this->mode === 'online' ? 'Online' : 'Physical',
            'Date' => $date,
            'Time' => $time,
            'Venue' => ($this->mode === 'online' ? $this->meetingLink : $this->venue) ?: 'Will be shared on the portal',
            'Instructions' => $this->instructions ?: 'None',
            'Reason' => $this->reason ?: 'Not specified',
            'Login Link' => $this->loginUrl,
        ]];
    }
}
