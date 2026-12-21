<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the artist: booking recorded as confirmed, or cancelled. */
class BookingStatusMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    /** @param array<string, string|null> $details */
    public function __construct(
        public readonly string $artistName,
        public readonly string $status,          // confirmed | cancelled
        public readonly array $details,
        public readonly ?string $remarks,
        public readonly string $viewUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        $title = $this->details['Requirement'] ?? config('portal.name');

        return new Envelope(subject: $this->status === 'confirmed' ? "Booking Confirmed: {$title}" : "Booking Cancelled: {$title}");
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.booking-status');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        $d = $this->details;

        return [$this->status === 'confirmed' ? 'booking_confirmed' : 'booking_cancelled', [
            'Recipient Name' => $this->artistName,
            'Event Name' => $d['Requirement'] ?? '',
            'Event ID' => $d['Reference'] ?? '',
            'Organiser' => $d['Organised by'] ?? '',
            'Date' => $d['Event date'] ?? '',
            'Venue' => $d['Venue'] ?? '',
            'Remarks' => $this->remarks ?: 'None',
            'View Link' => $this->viewUrl,
        ]];
    }
}
