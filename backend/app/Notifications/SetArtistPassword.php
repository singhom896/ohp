<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class SetArtistPassword extends Notification
{
    use Queueable;

    public function __construct(private readonly string $token)
    {
    }

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    /** The "Set your password" email from Administration -> Email & SMS Templates (account_setup_link). */
    public function toMail(object $notifiable): MailMessage|\App\Mail\SetArtistPasswordMail
    {
        if (app(\App\Services\MessageTemplateService::class)->active('email', 'account_setup_link')) {
            return (new \App\Mail\SetArtistPasswordMail($this->token))->to((string) $notifiable->email);
        }

        return (new MailMessage())
            ->subject('Set your '.config('portal.name').' password')
            ->greeting('Welcome to the '.config('portal.name'))
            ->line('Your registration has been received. Use the secure link below to set your account password and activate your account.')
            ->action('Set account password', rtrim((string) config('app.frontend_url'), '/').'/set-password?token='.urlencode($this->token))
            ->line('This link expires in 24 hours. If you did not submit this registration, you can ignore this email.');
    }
}
