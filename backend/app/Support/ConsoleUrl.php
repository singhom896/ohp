<?php

namespace App\Support;

/**
 * Address of a page after login on the Next.js website, e.g. to('/profile') =>
 * https://site/admin/profile. The prefix is the same for every role; it must
 * match NEXT_PUBLIC_CONSOLE_BASE of the frontend.
 */
class ConsoleUrl
{
    public static function to(string $path): string
    {
        $base = trim((string) config('app.console_base'), " /") ?: 'admin';

        return rtrim((string) config('app.frontend_url', config('app.url')), '/').'/'.$base.'/'.ltrim($path, '/');
    }
}
