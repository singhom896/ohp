<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use RuntimeException;

/**
 * DPDP: private storage for KYC documents (copy of the identity proof of an
 * artist / group representative / organisation, and the Engagement Partner's
 * supporting document).
 *
 * Files live on the `kyc` disk (storage/app/private), never under public/.
 * Their stored paths start with "kyc/" so every existing upload helper
 * (ConsoleScope::uploadUrl, MobileController::uploadUrl, PublicUrl::upload)
 * can tell them apart from public uploads and hand out a short-lived signed
 * link instead, and only to:
 *   - a verifier (config dpdp.verifier_roles: Super Admin, Admin, ZCC), or
 *   - the account the document belongs to (or the Individual Artist who owns
 *     that group account).
 * Anyone else gets null, as if no file had been uploaded.
 */
final class KycStorage
{
    public const DISK = 'kyc';
    public const PREFIX = 'kyc/';

    public static function isKyc(?string $path): bool
    {
        return is_string($path) && str_starts_with($path, self::PREFIX);
    }

    /** Store an upload privately. $folder: identity | partner-documents. */
    public static function store(UploadedFile $file, string $folder): string
    {
        $path = $file->store(self::PREFIX.trim($folder, '/'), self::DISK);
        if (! is_string($path)) {
            throw new RuntimeException('The document could not be saved. Please try again.');
        }

        return $path;
    }

    /** Delete a stored upload from whichever disk holds it (KYC or public). */
    public static function delete(?string $path): void
    {
        if (! $path) {
            return;
        }
        Storage::disk(self::isKyc($path) ? self::DISK : 'public_uploads')->delete($path);
    }

    /** Can $viewer open this KYC document? */
    public static function canView(?User $viewer, string $path): bool
    {
        if (! $viewer) {
            return false;
        }
        if (Pii::isVerifier($viewer)) {
            return true;
        }

        $ids = $viewer->linkedAccounts()->pluck('id')->map(fn ($id) => (int) $id)->all();

        return in_array(self::ownerOf($path), $ids, true);
    }

    /** User id the document belongs to (live profile, partner profile or a profile revision). */
    public static function ownerOf(string $path): ?int
    {
        foreach (['artist_registrations', 'artist_group_details', 'artist_institution_details'] as $table) {
            if ($id = DB::table($table)->where('identity_document', $path)->value('user_id')) {
                return (int) $id;
            }
        }
        if ($id = DB::table('engagement_partner_profiles')->where('document_path', $path)->value('user_id')) {
            return (int) $id;
        }
        $id = DB::table('artist_profile_revisions')
            ->whereRaw("snapshot->'files'->>'identity_document' = ?", [$path])
            ->orderByDesc('id')->value('user_id');

        return $id ? (int) $id : null;
    }

    /**
     * Signed, short-lived link to the document for the signed-in user, or null
     * when they may not open it. The signature is relative (path + query only)
     * so it stays valid behind the Next.js proxy / another host name.
     */
    public static function url(?string $path, ?User $viewer = null): ?string
    {
        if (! self::isKyc($path)) {
            return null;
        }
        $viewer ??= auth('api')->user();
        if (! self::canView($viewer, $path)) {
            return null;
        }

        $relative = URL::temporarySignedRoute(
            'kyc.file',
            now()->addMinutes(config('dpdp.kyc_url_ttl', 15)),
            ['path' => $path, 'viewer' => $viewer->id],
            absolute: false,
        );

        return rtrim(url('/'), '/').'/'.ltrim($relative, '/');
    }
}
