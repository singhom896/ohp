<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Console menu: "ZCC Transfers" is now "Transfer of Profile" (ZCCs, SNA, NSD, CCRT and Kalakshetra all use it). */
return new class extends Migration
{
    public function up(): void
    {
        DB::table('modules')->where('page_url', '/zcc-transfers')->update(['module_name' => 'Transfer of Profile', 'updated_at' => now()]);
    }

    public function down(): void
    {
        DB::table('modules')->where('page_url', '/zcc-transfers')->update(['module_name' => 'ZCC Transfers', 'updated_at' => now()]);
    }
};
