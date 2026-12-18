<?php

// Global helpers used by the API (routes/api.php). Loaded via composer.json autoload.files.

if (!function_exists('genderOptions')) {
    function genderOptions()
    {
        return [
            '1' => 'Male',
            '2' => 'Female',
            '4' => 'Transgender', // 3 was "Others" (retired); never reuse it
        ];
    }
}
if (!function_exists('statusoptions')) {
    function statusoptions()
    {
        return [
            '0' => 'Save and Unpublish',
            '1' => 'Save and Publish',
        ];
    }
}
if (!function_exists('pagetype')) {
    function pagetype()
    {
        return [
            '1' => 'Custom',
            '2' => 'Content',
            '3' => 'Document',
        ];
    }
}
if (!function_exists('targettype')) {
    function targettype()
    {
        return [
            '_self' => '_self',
            '_blank' => '_blank',
        ];
    }
}
if (! function_exists('generateRegistrationNumber')) {
    /**
     * Registration ID for a new account: OH-AI / OH-AG / OH-AO / OH-EP-NNNNN
     * (App\Support\RegistrationNumber) for artist and partner accounts; other
     * roles keep the older "REG..." format.
     */
    function generateRegistrationNumber(int $userId, ?int $roleId = null): string
    {
        $roleId ??= (int) \Illuminate\Support\Facades\DB::table('users')->where('id', $userId)->value('role_id');

        return \App\Support\RegistrationNumber::forUser($userId, $roleId)
            ?? 'REG' . now()->timestamp . '-' . str_pad((string) $userId, 6, '0', STR_PAD_LEFT);
    }
}

/*
|--------------------------------------------------------------------------
| DPDP: encryption helpers (Laravel Crypt, AES-256 with APP_KEY)
|--------------------------------------------------------------------------
| encryptData('9876543210')      -> "eyJpdiI6..." (different every call)
| decryptData('eyJpdiI6...')     -> "9876543210"
| decryptData('plain text')      -> "plain text"  (not encrypted: returned as is)
| hashData('Ro@Gmail.com ')      -> 64-char HMAC (same every call; for lookups / unique checks)
|
| Keep APP_KEY safe and unchanged: with a different key, encrypted data cannot be read back.
*/

if (! function_exists('encryptData')) {
    /** Encrypt a value. null / '' are returned unchanged. */
    function encryptData(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return $value;
        }

        return \Illuminate\Support\Facades\Crypt::encryptString((string) $value);
    }
}

if (! function_exists('decryptData')) {
    /**
     * Decrypt a value made by encryptData() (or Laravel's 'encrypted' cast).
     * A value that is not encrypted (old plain-text rows) is returned as is.
     */
    function decryptData(mixed $value): ?string
    {
        if ($value === null || $value === '') {
            return $value;
        }

        try {
            return \Illuminate\Support\Facades\Crypt::decryptString((string) $value);
        } catch (\Illuminate\Contracts\Encryption\DecryptException) {
            return (string) $value;
        }
    }
}

if (! function_exists('hashData')) {
    /**
     * Blind index: HMAC-SHA256 of the trimmed, lower-cased value (email / mobile),
     * for searching and unique checks on encrypted columns. null for an empty value.
     */
    function hashData(mixed $value): ?string
    {
        return \App\Database\Dpdp\EncryptedColumns::hash($value); // same as users.email_hash / phone_hash
    }
}
