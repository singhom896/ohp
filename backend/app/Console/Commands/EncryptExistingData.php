<?php

namespace App\Console\Commands;

use App\Database\Dpdp\EncryptedColumns;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/**
 * DPDP (one-time): encrypt personal data stored as plain text before Phase 2
 * and fill the blind indexes (users.email_hash, users.phone_hash).
 *
 * Reads go through the DPDP connection (values come back decrypted) and every
 * row is written back through it (values are encrypted, hashes recomputed), so
 * running it again is harmless. Each table is processed in one transaction.
 *
 *   php artisan dpdp:encrypt-existing --dry-run   count plain-text values only
 *   php artisan dpdp:encrypt-existing             encrypt + fill hashes
 *   php artisan dpdp:encrypt-existing --rehash    recompute hashes only (after changing DPDP_HASH_KEY)
 *   php artisan dpdp:encrypt-existing --decrypt   write everything back as plain text (rollback)
 *
 * Take a database backup first. Data encrypted with one APP_KEY cannot be read with another.
 */
class EncryptExistingData extends Command
{
    protected $signature = 'dpdp:encrypt-existing
        {--dry-run : Only count the values still stored as plain text}
        {--rehash : Only recompute email_hash / phone_hash}
        {--decrypt : Store every encrypted value as plain text again (rollback)}
        {--chunk=200 : Rows per batch}';

    protected $description = 'Encrypt existing personal data (DPDP) and fill the blind index (_hash) columns';

    public function handle(): int
    {
        if (! config('app.key')) {
            $this->error('APP_KEY is not set.');

            return self::FAILURE;
        }

        foreach (EncryptedColumns::TABLES as $table => $columns) {
            $this->line("<info>$table</info>");
            $this->report($table, $columns, 'before');

            if ($this->option('dry-run')) {
                continue;
            }

            $count = 0;
            DB::transaction(function () use ($table, $columns, &$count) {
                DB::table($table)->select(array_merge(['id'], array_keys($columns)))->orderBy('id')
                    ->chunkById((int) $this->option('chunk'), function ($rows) use ($table, $columns, &$count) {
                        foreach ($rows as $row) {
                            $this->processRow($table, $columns, $row);
                            $count++;
                        }
                    });
            });

            $this->line("  $count row(s) processed.");
            $this->report($table, $columns, 'after');
        }

        if ($this->option('dry-run')) {
            $this->info('Dry run: nothing was changed.');
        } else {
            $this->info($this->option('decrypt') ? 'Personal data is stored as plain text again.' : 'Personal data is encrypted and the hash columns are filled.');
        }

        return self::SUCCESS;
    }

    private function processRow(string $table, array $columns, object $row): void
    {
        $plain = [];
        foreach (array_keys($columns) as $column) {
            $plain[$column] = $row->{$column}; // already decrypted by the DPDP connection
        }

        if ($this->option('decrypt')) {
            // Raw statement: bypasses the encrypting query builder on purpose.
            $sets = implode(', ', array_map(fn ($c) => "\"$c\" = ?", array_keys($plain)));
            DB::update("UPDATE \"$table\" SET $sets WHERE id = ?", [...array_values($plain), $row->id]);

            return;
        }

        if ($this->option('rehash')) {
            $hashes = [];
            foreach ($columns as $column => $hashColumn) {
                if ($hashColumn) {
                    $hashes[$hashColumn] = EncryptedColumns::hash($plain[$column]);
                }
            }
            if ($hashes) {
                $sets = implode(', ', array_map(fn ($c) => "\"$c\" = ?", array_keys($hashes)));
                DB::update("UPDATE \"$table\" SET $sets WHERE id = ?", [...array_values($hashes), $row->id]);
            }

            return;
        }

        // Through the DPDP builder: encrypts the values and writes the hashes.
        DB::table($table)->where('id', $row->id)->update($plain);
    }

    /** Count of non-empty values still stored as plain text, per column. */
    private function report(string $table, array $columns, string $when): void
    {
        $parts = [];
        foreach ($columns as $column => $hashColumn) {
            $plain = DB::table($table)->whereNotNull($column)->whereRaw("\"$column\"::text <> ''")
                ->whereRaw("\"$column\"::text NOT LIKE 'eyJpdiI6%'")->count();
            $parts[] = "$column: $plain plain";
            if ($hashColumn && $when === 'after' && ! $this->option('decrypt')) {
                $missing = DB::table($table)->whereNotNull($column)->whereNull($hashColumn)->count();
                $parts[] = "$hashColumn missing: $missing";
            }
        }
        $this->line("  $when: ".implode(', ', $parts));
    }
}
