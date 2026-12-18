<?php

namespace App\Database\Dpdp;

use Illuminate\Contracts\Database\Query\Expression;
use Illuminate\Database\Query\Builder;

/**
 * Query builder for the DPDP connection (see EncryptedColumns):
 *  - insert / update on an encrypted table: encrypts its columns, fills *_hash;
 *  - where / whereIn on email / mobile (any alias of users): compares *_hash;
 *    LIKE / ILIKE becomes an exact match on the hash;
 *  - a comparison with any other encrypted column cannot match ciphertext and
 *    is turned into a false condition (null checks still work).
 */
class DpdpQueryBuilder extends Builder
{
    /** Aliases known to the enclosing query (for nested where closures / subqueries). */
    public array $inheritedAliases = [];

    private const LIKE = ['like', 'ilike', 'not like', 'not ilike'];

    // ------------------------------------------------------------------ where

    public function where($column, $operator = null, $value = null, $boolean = 'and')
    {
        if (is_string($column) && ($ref = $this->encryptedRef($column))) {
            [$value, $operator] = $this->prepareValueAndOperator($value, $operator, func_num_args() === 2);

            if ($value !== null && ! $value instanceof Expression && ! $value instanceof \Closure) {
                $op = strtolower((string) $operator);
                $negated = in_array($op, ['!=', '<>', 'not like', 'not ilike'], true);

                if ($ref['hash'] && (in_array($op, ['=', '!=', '<>'], true) || in_array($op, self::LIKE, true))) {
                    $plain = in_array($op, self::LIKE, true) ? stripslashes(str_replace('%', '', (string) $value)) : $value;
                    $hash = EncryptedColumns::hash($plain);
                    if ($hash === null) {
                        return $this->whereRaw($negated ? '1 = 1' : '1 = 0', [], $boolean);
                    }

                    return parent::where($ref['prefix'].$ref['hash'], $negated ? '!=' : '=', $hash, $boolean);
                }

                // Ciphertext cannot be compared, searched or ranged in SQL.
                return $this->whereRaw($negated ? '1 = 1' : '1 = 0', [], $boolean);
            }

            return parent::where($column, $operator, $value, $boolean);
        }

        return func_num_args() === 2 ? parent::where($column, $operator) : parent::where($column, $operator, $value, $boolean);
    }

    public function whereIn($column, $values, $boolean = 'and', $not = false)
    {
        if (is_string($column) && ($ref = $this->encryptedRef($column)) && (is_array($values) || $values instanceof \Traversable)) {
            if (! $ref['hash']) {
                return $this->whereRaw($not ? '1 = 1' : '1 = 0', [], $boolean);
            }
            $hashes = array_values(array_filter(array_map([EncryptedColumns::class, 'hash'], is_array($values) ? $values : iterator_to_array($values))));

            return parent::whereIn($ref['prefix'].$ref['hash'], $hashes, $boolean, $not);
        }

        return parent::whereIn($column, $values, $boolean, $not);
    }

    // ------------------------------------------------------------------ writes

    public function insert(array $values)
    {
        return parent::insert($this->encryptValues($values));
    }

    public function insertGetId(array $values, $sequence = null)
    {
        return parent::insertGetId($this->encryptRow($values), $sequence);
    }

    public function insertOrIgnore(array $values)
    {
        return parent::insertOrIgnore($this->encryptValues($values));
    }

    public function update(array $values)
    {
        return parent::update($this->encryptRow($values));
    }

    public function upsert(array $values, array|string $uniqueBy, ?array $update = null)
    {
        return parent::upsert($this->encryptValues($values), $uniqueBy, $update);
    }

    // ------------------------------------------------------------------ nested queries keep the aliases

    public function newQuery()
    {
        $query = parent::newQuery();
        $query->inheritedAliases = $this->aliases();

        return $query;
    }

    // ------------------------------------------------------------------ helpers

    private function encryptValues(array $values): array
    {
        if ($values === []) {
            return $values;
        }

        return is_array(reset($values)) ? array_map(fn ($row) => $this->encryptRow($row), $values) : $this->encryptRow($values);
    }

    private function encryptRow(array $row): array
    {
        $table = $this->baseTable();
        $columns = $table ? EncryptedColumns::columnsFor($table) : [];
        if (! $columns) {
            return $row;
        }

        foreach ($row as $key => $value) {
            $column = is_string($key) ? substr($key, (int) strrpos('.'.$key, '.')) : null;
            if ($column === null || ! array_key_exists($column, $columns) || $value instanceof Expression) {
                continue;
            }
            if ($hashColumn = $columns[$column]) {
                $row[$hashColumn] = EncryptedColumns::hash($value);
            }
            $row[$key] = EncryptedColumns::encrypt($column, $value);
        }

        return $row;
    }

    /** ['prefix' => 'u.', 'column' => 'email', 'hash' => 'email_hash'|null] when $column is encrypted. */
    private function encryptedRef(string $column): ?array
    {
        if (str_contains($column, ' ') || str_contains($column, '(')) {
            return null;
        }
        $parts = explode('.', $column);
        $name = array_pop($parts);
        $qualifier = $parts ? end($parts) : null;

        $table = $qualifier === null ? $this->baseTable() : ($this->aliases()[$qualifier] ?? $qualifier);
        $columns = $table ? EncryptedColumns::columnsFor($table) : [];
        if (! array_key_exists($name, $columns)) {
            return null;
        }

        return ['prefix' => $qualifier === null ? '' : implode('.', $parts).'.', 'column' => $name, 'hash' => $columns[$name]];
    }

    /** Real table of the FROM clause (alias stripped). */
    private function baseTable(): ?string
    {
        return is_string($this->from) ? $this->splitTable($this->from)[0] : null;
    }

    /** alias => table for FROM, joins and enclosing queries. */
    private function aliases(): array
    {
        $map = $this->inheritedAliases;
        foreach (array_merge([$this->from], array_map(fn ($j) => $j->table, $this->joins ?? [])) as $t) {
            if (is_string($t)) {
                [$table, $alias] = $this->splitTable($t);
                $map[$alias] = $table;
                $map[$table] = $table;
            }
        }

        return $map;
    }

    /** 'users as u' => ['users', 'u']; 'users' => ['users', 'users']. */
    private function splitTable(string $from): array
    {
        $parts = preg_split('/\s+as\s+/i', trim($from));
        $table = trim($parts[0]);
        $table = str_contains($table, '.') ? substr($table, strrpos($table, '.') + 1) : $table; // schema.table

        return [$table, trim($parts[1] ?? $table)];
    }
}
