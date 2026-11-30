<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Sidebar: Artist Management -> "Artist Registration" is now "Registered Artist". */
return new class extends Migration
{
    public function up(): void
    {
        $this->rename('Artist Registration', 'Registered Artist');
    }

    public function down(): void
    {
        $this->rename('Registered Artist', 'Artist Registration');
    }

    private function rename(string $from, string $to): void
    {
        DB::table('modules')->where('page_url', '/artist')->where('module_name', $from)
            ->update(['module_name' => $to, 'updated_at' => now()]);
    }
};
