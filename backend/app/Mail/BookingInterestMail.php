<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** To the organisation: a matched artist is interested in its requirement. */
class BookingInterestMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    /** @param array<string, string|null> $details */
    public function __construct(
        public readonly string $contactName,
        public readonly string $artistName,
        public readonly string $artistType,
        public readonly ?string $artistEmail,
        public readonly ?string $artistMobile,
        public readonly ?string $note,
        public readonly array $details,
        public readonly string $viewUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: $this->artistName.' is interested in your requirement '.($this->details['Reference'] ?? ''));
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.booking-interest');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        $d = $this->details;

        return ['artist_response_received', [
            'Recipient Name' => $this->contactName ?: 'Sir/Madam',
            'Artist Name' => $this->artistName,
            'Event Name' => $d['Opportunity'] ?? '',
            'Event ID' => $d['Reference'] ?? '',
            'Date' => $d['Event date'] ?? '',
            'Response' => $d['Response'] ?? '',
            'Message' => $this->note ?: 'None',
            'View Link' => $this->viewUrl,
        ]];
    }
}
