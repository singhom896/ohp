<?php

namespace App\Support;

/**
 * Absolute URLs for files under backend/public, for code outside the API
 * controllers (shared services used by the web API and the mobile API).
 * Same result as ConsoleScope::fileUrl() / uploadUrl().
 */
final class PublicUrl
{
    public static function file(?string $path): ?string
    {
        if (! $path) {
            return null;
        }
        if (preg_match('#^https?://#i', $path)) {
            return $path;
        }

        $url = asset(ltrim($path, '/'));
        if (str_starts_with($url, '/')) {
            $parts = parse_url((string) config('app.url'));
            $origin = ($parts['scheme'] ?? 'http').'://'.($parts['host'] ?? 'localhost')
                .(isset($parts['port']) ? ':'.$parts['port'] : '');
            $url = $origin.$url;
        }

        return $url;
    }

    /** URL for a path stored on the `public_uploads` disk (public/uploads). */
    public static function upload(?string $path): ?string
    {
        // DPDP: KYC documents are private: a signed link for a verifier / the owner, else null.
        if (KycStorage::isKyc($path)) {
            return KycStorage::url($path);
        }

        return $path ? self::file('uploads/'.ltrim($path, '/')) : null;
    }
}
