<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** Newsletter: a newly published upcoming event. */
class NewsletterEventMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly array $details,
        public readonly string $unsubscribeUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: 'Upcoming Event: '.$this->details['title'].' - '.config('portal.name'));
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.newsletter-event');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        $d = $this->details;

        return ['newsletter_upcoming_event', [
            'Event Name' => $d['title'] ?? '',
            'Date' => $d['when'] ?? '',
            'Venue' => ($d['location'] ?? null) ?: 'Will be announced',
            'Description' => $d['description'] ?? '',
            'View Link' => $d['detail_url'] ?? '',
            'Unsubscribe Link' => $this->unsubscribeUrl,
        ]];
    }
}
