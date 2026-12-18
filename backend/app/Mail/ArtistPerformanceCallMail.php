<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the artist: called for a performance (physical / online), rescheduled or cancelled. */
class ArtistPerformanceCallMail extends Mailable
{
    use Queueable, SerializesModels;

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
        return new Envelope(subject: config('portal.name').' - '.match ($this->event) {
            'rescheduled' => 'Performance Rescheduled',
            'cancelled' => 'Performance Cancelled',
            default => 'Invitation for Performance',
        });
    }

    public function content(): Content
    {
        return new Content(view: 'emails.artist-performance-call');
    }
}
