<?php

namespace App\Mail\Concerns;

use App\Services\MessageTemplateService;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

/**
 * A portal email whose subject and text come from Administration -> Email & SMS
 * Templates. The mailable names its template and values in templateFor();
 * envelope() / content() use templateEnvelope() / templateContent() first and
 * fall back to their built-in view only when the template is missing.
 * EmailService does not send it when the Super Admin has switched it off.
 */
trait UsesMessageTemplate
{
    /** @var array{subject: string, html: string, text: string}|false|null */
    private array|false|null $renderedTemplate = null;

    /** @return array{0: string, 1: array<string, string|null>}|null [template code, placeholder values] */
    abstract protected function templateFor(): ?array;

    /** True when the Super Admin has switched this email off. */
    public function switchedOff(): bool
    {
        $t = $this->templateFor();

        return $t !== null && app(MessageTemplateService::class)->isSwitchedOff('email', $t[0]);
    }

    protected function templateEnvelope(): ?Envelope
    {
        $t = $this->renderTemplate();

        return $t ? new Envelope(subject: $t['subject']) : null;
    }

    protected function templateContent(): ?Content
    {
        $t = $this->renderTemplate();

        return $t ? new Content(
            view: 'emails.template',
            text: 'emails.template-text',
            with: ['bodyHtml' => $t['html'], 'bodyText' => $t['text'], 'mailSubject' => $t['subject']],
        ) : null;
    }

    /** "21 December 2026, 06:30 PM IST" -> ["21 December 2026", "06:30 PM IST"] */
    protected static function splitDateTime(?string $when): array
    {
        $parts = explode(', ', (string) $when, 2);

        return [$parts[0] ?? '', $parts[1] ?? ''];
    }

    protected static function loginLink(): string
    {
        return rtrim((string) config('app.frontend_url', config('app.url')), '/') . '/login';
    }

    /** @return array{subject: string, html: string, text: string}|null */
    private function renderTemplate(): ?array
    {
        if ($this->renderedTemplate === null) {
            $t = $this->templateFor();
            $values = $t ? array_map(fn ($v) => (string) ($v ?? ''), $t[1]) : [];
            $this->renderedTemplate = $t ? (app(MessageTemplateService::class)->renderEmail($t[0], $values) ?? false) : false;
        }

        return $this->renderedTemplate ?: null;
    }
}
