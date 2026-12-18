<?php

namespace App\Database\Dpdp;

use Illuminate\Database\PostgresConnection;

/**
 * PostgreSQL connection that hands out DpdpQueryBuilder and decrypts every
 * encrypted value in query results, whatever the table, column alias or
 * query style (Eloquent, DB::table(), joins, DB::select()).
 * Registered in AppServiceProvider::register(). See EncryptedColumns.
 */
class DpdpPostgresConnection extends PostgresConnection
{
    public function query()
    {
        return new DpdpQueryBuilder($this, $this->getQueryGrammar(), $this->getPostProcessor());
    }

    public function select($query, $bindings = [], $useReadPdo = true)
    {
        return array_map([$this, 'decryptRow'], parent::select($query, $bindings, $useReadPdo));
    }

    public function cursor($query, $bindings = [], $useReadPdo = true)
    {
        foreach (parent::cursor($query, $bindings, $useReadPdo) as $row) {
            yield $this->decryptRow($row);
        }
    }

    public function decryptRow(mixed $row): mixed
    {
        if (is_object($row)) {
            foreach (get_object_vars($row) as $key => $value) {
                if (EncryptedColumns::isEncrypted($value)) {
                    $row->{$key} = $this->plain((string) $key, $value);
                }
            }
        } elseif (is_array($row)) {
            foreach ($row as $key => $value) {
                if (EncryptedColumns::isEncrypted($value)) {
                    $row[$key] = $this->plain((string) $key, $value);
                }
            }
        }

        return $row;
    }

    private function plain(string $key, string $value): mixed
    {
        $plain = EncryptedColumns::decrypt($value);
        foreach (EncryptedColumns::INTEGER_COLUMNS as $column) {
            if (($key === $column || str_ends_with($key, '_'.$column)) && is_string($plain) && ctype_digit($plain)) {
                return (int) $plain;
            }
        }

        return $plain;
    }
}
