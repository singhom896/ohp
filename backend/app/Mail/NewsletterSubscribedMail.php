<?php

namespace App\Mail;

use App\Mail\Concerns\UsesMessageTemplate;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/** Newsletter: subscription confirmed, with the unsubscribe link. */
class NewsletterSubscribedMail extends Mailable
{
    use Queueable, SerializesModels, UsesMessageTemplate;

    public function __construct(
        public readonly string $email,
        public readonly string $unsubscribeUrl,
    ) {}

    public function envelope(): Envelope
    {
        if ($e = $this->templateEnvelope()) {
            return $e;
        }

        return new Envelope(subject: config('portal.name').' - Newsletter subscription confirmed');
    }

    public function content(): Content
    {
        if ($c = $this->templateContent()) {
            return $c;
        }

        return new Content(view: 'emails.newsletter-subscribed');
    }

    /** Administration -> Email & SMS Templates (the built-in view is used when the template is missing). */
    protected function templateFor(): ?array
    {
        return ['alerts_subscription_confirmed', ['Unsubscribe Link' => $this->unsubscribeUrl]];
    }
}
