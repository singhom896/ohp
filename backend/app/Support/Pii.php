<?php

namespace App\Support;

use App\Models\User;

/**
 * DPDP: masking of personal data in console / partner API responses.
 *
 * Verifiers (config dpdp.verifier_roles: Super Admin, Admin, ZCC Nodal
 * Officers) see the real values; every other viewer (e.g. Ministry) gets a
 * masked value of the same shape, so response contracts do not change:
 *
 *   email   rohit.sharma@gmail.com -> ro**********@gmail.com
 *   mobile  9876543210             -> 98XXXXXX10
 *   id no.  ABCDE1234F             -> XXXXXX234F   (last 4 kept)
 *   text    12, MG Road, Pune      -> 12**************
 *
 * Use only on read-only screens: never on a form a user edits and saves back.
 */
final class Pii
{
    public static function isVerifier(?User $user): bool
    {
        return $user !== null && in_array((int) $user->role_id, config('dpdp.verifier_roles', [1, 2, 8, 12]), true);
    }

    /** Should values be masked for this viewer (default: the signed-in API user)? */
    public static function shouldMask(?User $viewer = null): bool
    {
        return ! self::isVerifier($viewer ?? auth('api')->user());
    }

    public static function email(?string $value, ?User $viewer = null): ?string
    {
        return self::shouldMask($viewer) ? self::maskEmail($value) : $value;
    }

    public static function mobile(?string $value, ?User $viewer = null): ?string
    {
        return self::shouldMask($viewer) ? self::maskMobile($value) : $value;
    }

    public static function idNumber(?string $value, ?User $viewer = null): ?string
    {
        return self::shouldMask($viewer) ? self::maskId($value) : $value;
    }

    public static function text(?string $value, ?User $viewer = null): ?string
    {
        return self::shouldMask($viewer) ? self::maskText($value) : $value;
    }

    // ---------------------------------------------------------------- raw maskers

    public static function maskEmail(?string $email): ?string
    {
        if ($email === null || $email === '' || ! str_contains($email, '@')) {
            return self::maskText($email);
        }
        [$local, $domain] = explode('@', $email, 2);
        $keep = mb_substr($local, 0, min(2, mb_strlen($local) - 1)); // never the whole local part

        return $keep.str_repeat('*', max(3, mb_strlen($local) - mb_strlen($keep))).'@'.$domain;
    }

    public static function maskMobile(?string $mobile): ?string
    {
        if ($mobile === null || $mobile === '') {
            return $mobile;
        }
        $digits = preg_replace('/\D/', '', $mobile);
        if (strlen($digits) < 6) {
            return str_repeat('X', strlen($digits));
        }

        return substr($digits, 0, 2).str_repeat('X', strlen($digits) - 4).substr($digits, -2);
    }

    public static function maskId(?string $id): ?string
    {
        if ($id === null || $id === '') {
            return $id;
        }
        $len = mb_strlen($id);
        if ($len <= 4) {
            return str_repeat('X', $len);
        }

        return str_repeat('X', $len - 4).mb_substr($id, -4);
    }

    public static function maskText(?string $text): ?string
    {
        if ($text === null || $text === '') {
            return $text;
        }
        $len = mb_strlen($text);

        return mb_substr($text, 0, min(2, $len)).str_repeat('*', max(3, min(16, $len - 2)));
    }
}
