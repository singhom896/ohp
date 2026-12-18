<?php

namespace App\Database\Dpdp;

use DateTimeInterface;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Support\Facades\Crypt;

/**
 * DPDP Act 2023: personal data encrypted at rest (AES-256-CBC through
 * Laravel's Crypt, the same as the 'encrypted' Eloquent cast).
 *
 * Encryption is applied by the database connection (DpdpPostgresConnection +
 * DpdpQueryBuilder), not by model casts, because most of this application reads
 * and writes these tables with DB::table() / joins, which casts never see:
 *  - insert / update on a listed table encrypts the listed columns and fills
 *    the blind index (*_hash) used for lookups;
 *  - where('email' | 'u.email' | ..., $value) becomes where('email_hash', hmac),
 *    LIKE searches become an exact match (agreed: exact-match search);
 *  - every selected value that is an encrypted payload is decrypted.
 *
 * Kept as plain text (searchable / public): full_name, names of groups and
 * organisations, art forms, state, district, city, pincode, regno, social media.
 */
final class EncryptedColumns
{
    /** table => [column => blind index column or null]. */
    public const TABLES = [
        'users' => [
            'email' => 'email_hash',
            'mobile' => 'phone_hash',
            'dob' => null,
            'gender' => null,
            'address' => null,
        ],
        'engagement_partner_profiles' => [
            'contact_person' => null,
            'official_email' => null,
            'contact_number' => null,
            'document_no' => null,
            'address' => null,
        ],
        // Correction requests carry current / requested personal data.
        'data_requests' => [
            'fields' => null,
            'details' => null,
        ],
    ];

    /** Decrypted values of these columns are returned as integers (they were integer columns). */
    public const INTEGER_COLUMNS = ['gender'];

    /** Every Laravel Crypt payload starts with base64('{"iv":'). */
    private const PREFIX = 'eyJpdiI6';

    public static function columnsFor(string $table): array
    {
        return self::TABLES[$table] ?? [];
    }

    public static function isEncrypted(mixed $value): bool
    {
        return is_string($value) && str_starts_with($value, self::PREFIX) && strlen($value) > 100;
    }

    public static function encrypt(string $column, mixed $value): mixed
    {
        if ($value === null || $value === '' || self::isEncrypted($value)) {
            return $value;
        }
        if ($column === 'dob') {
            $value = self::normaliseDate($value);
        }

        return Crypt::encryptString((string) $value);
    }

    public static function decrypt(mixed $value): mixed
    {
        if (! self::isEncrypted($value)) {
            return $value;
        }
        try {
            return Crypt::decryptString($value);
        } catch (DecryptException) {
            return $value; // not ours / wrong key: leave untouched
        }
    }

    /** Blind index: HMAC-SHA256 of the trimmed, lower-cased plain value; null when empty. */
    public static function hash(mixed $value): ?string
    {
        $value = mb_strtolower(trim((string) self::decrypt($value)));
        if ($value === '') {
            return null;
        }
        $key = (string) (config('dpdp.hash_key') ?: config('app.key'));

        return hash_hmac('sha256', $value, $key);
    }

    /** Dates are kept as Y-m-d (as the former date column returned them). */
    private static function normaliseDate(mixed $value): string
    {
        if ($value instanceof DateTimeInterface) {
            return $value->format('Y-m-d');
        }
        $value = trim((string) $value);

        return preg_match('/^(\d{4}-\d{2}-\d{2})[ T]\d{2}:\d{2}/', $value, $m) ? $m[1] : $value;
    }
}
