<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * To an artist whose profile fits a newly published opportunity, or (invited)
 * whom an Engagement Partner has sent an engagement request.
 */
class BookingMatchMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    /** @param array<string, string|null> $details */
    public function __construct(
        public readonly string $artistName,
        public readonly array $details,
        public readonly string $viewUrl,
        public readonly bool $invited = false,
        public readonly ?string $inviteMessage = null,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        $title = $this->details['Requirement'] ?? config('portal.name');

        return new Envelope(subject: ($this->invited ? 'Engagement Request: ' : 'New Performance Opportunity: ').$title);
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.booking-match');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        $d = $this->details;

        return [$this->invited ? 'opportunity_invitation' : 'new_opportunity_match', [
            'Recipient Name' => $this->artistName,
            'Event Name' => $d['Requirement'] ?? '',
            'Event ID' => $d['Reference'] ?? '',
            'Organiser' => ($d['Organised by'] ?? null) ?: 'An Engagement Partner',
            'Date' => $d['Event date'] ?? '',
            'Venue' => $d['Venue'] ?? '',
            'Response Deadline' => ($d['Respond by'] ?? null) ?: 'the date shown on the portal',
            'Message' => $this->inviteMessage ?: 'None',
            'View Link' => $this->viewUrl,
        ]];
    }
}
