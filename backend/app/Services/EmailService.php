<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Throwable;

class EmailService
{
    /**
     * Send a Mailable only when its config switch (config/mail_notifications.php) is on.
     * Never throws: a failed send is logged and reported as false.
     */
    /** Master switch: EMAIL_ENABLED in backend/.env. */
    public static function enabled(): bool
    {
        return (bool) config('mail_notifications.enabled', true);
    }

    public function send(string $to, string $mailable, array $data = [], bool $enabled = true): bool
    {
        if (! $enabled || ! self::enabled()) {
            return false;
        }

        try {
            $mail = new $mailable(...$data);
            // Switched off in Administration -> Email & SMS Templates.
            if (method_exists($mail, 'switchedOff') && $mail->switchedOff()) {
                Log::info('Email not sent: its template is switched off', ['mailable' => $mailable]);

                return false;
            }
            Mail::to($to)->send($mail);

            return true;
        } catch (Throwable $e) {
            Log::error('Email sending failed', [
                'to' => $to,
                'mailable' => $mailable,
                'error' => $e->getMessage(),
            ]);

            return false;
        }
    }
}
