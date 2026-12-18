<?php

namespace App\Console\Commands;

use App\Support\KycStorage;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * DPDP (one-time): move KYC documents uploaded before private storage existed
 * from public/uploads to the private `kyc` disk and rewrite every reference:
 *
 *   artist_registrations / artist_group_details / artist_institution_details.identity_document
 *   engagement_partner_profiles.document_path
 *   artist_profile_revisions.snapshot -> files.identity_document
 *
 * New path = "kyc/" + old path. Copies first, rewrites the database in one
 * transaction, and only then deletes the public copies. Safe to run again:
 * paths already under kyc/ are skipped.
 *
 *   php artisan dpdp:move-kyc-files --dry-run
 *   php artisan dpdp:move-kyc-files
 */
class MoveKycFiles extends Command
{
    protected $signature = 'dpdp:move-kyc-files
        {--dry-run : List what would be moved without changing anything}
        {--keep-originals : Do not delete the public copies after the move}';

    protected $description = 'Move existing identity proofs and partner supporting documents to private (KYC) storage';

    private const COLUMNS = [
        ['artist_registrations', 'identity_document'],
        ['artist_group_details', 'identity_document'],
        ['artist_institution_details', 'identity_document'],
        ['engagement_partner_profiles', 'document_path'],
    ];

    public function handle(): int
    {
        $public = Storage::disk('public_uploads');
        $kyc = Storage::disk(KycStorage::DISK);
        $dry = (bool) $this->option('dry-run');

        $paths = collect();
        foreach (self::COLUMNS as [$table, $column]) {
            $paths = $paths->merge(DB::table($table)->whereNotNull($column)->where($column, '!=', '')->pluck($column));
        }
        $paths = $paths->merge(DB::table('artist_profile_revisions')
            ->selectRaw("snapshot->'files'->>'identity_document' as p")
            ->whereRaw("COALESCE(snapshot->'files'->>'identity_document', '') <> ''")
            ->pluck('p'));
        $paths = $paths->map(fn ($p) => trim((string) $p))->filter()->reject(fn ($p) => KycStorage::isKyc($p))->unique()->values();

        if ($paths->isEmpty()) {
            $this->info('Nothing to move: every KYC document is already in private storage.');

            return self::SUCCESS;
        }

        $moved = [];
        $missing = [];
        foreach ($paths as $old) {
            $new = KycStorage::PREFIX.ltrim($old, '/');
            if (! $public->exists($old)) {
                $missing[] = $old;
                continue;
            }
            if (! $dry && ! $kyc->exists($new)) {
                $stream = $public->readStream($old);
                $ok = $kyc->writeStream($new, $stream);
                if (is_resource($stream)) {
                    fclose($stream);
                }
                if (! $ok || $kyc->size($new) !== $public->size($old)) {
                    $this->error("Copy failed, nothing changed for: $old");
                    continue;
                }
            }
            $moved[$old] = $new;
        }

        $this->table(['Public path', 'Private path'], collect($moved)->map(fn ($n, $o) => [$o, $n])->values()->all());
        foreach ($missing as $m) {
            $this->warn("File not found on public_uploads, reference left unchanged: $m");
        }
        if ($dry) {
            $this->info(count($moved).' file(s) would be moved. Run again without --dry-run to move them.');

            return self::SUCCESS;
        }

        DB::transaction(function () use ($moved) {
            foreach ($moved as $old => $new) {
                foreach (self::COLUMNS as [$table, $column]) {
                    DB::table($table)->where($column, $old)->update([$column => $new]);
                }
                DB::update(
                    "UPDATE artist_profile_revisions SET snapshot = jsonb_set(snapshot, '{files,identity_document}', to_jsonb(?::text)) WHERE snapshot->'files'->>'identity_document' = ?",
                    [$new, $old],
                );
            }
        });

        if (! $this->option('keep-originals')) {
            foreach (array_keys($moved) as $old) {
                $public->delete($old);
            }
        }

        $this->info(count($moved).' KYC document(s) moved to private storage'.($this->option('keep-originals') ? ' (public copies kept).' : '.'));

        return self::SUCCESS;
    }
}
