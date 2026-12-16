<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** FAQ page: the registration status is now shown as "Verified" instead of "Approved". */
return new class extends Migration
{
    private const OLD = 'Under review, Approved or Rejected';

    private const NEW = 'Under review, Verified or Rejected';

    public function up(): void
    {
        $this->replace(self::OLD, self::NEW);
    }

    public function down(): void
    {
        $this->replace(self::NEW, self::OLD);
    }

    private function replace(string $from, string $to): void
    {
        DB::table('contents')->where('content', 'like', "%{$from}%")
            ->update(['content' => DB::raw('REPLACE(content, ' . DB::getPdo()->quote($from) . ', ' . DB::getPdo()->quote($to) . ')')]);
    }
};
