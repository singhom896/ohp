<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Console menu: "Art / Performance Centres" -> "Performance Centres". */
return new class extends Migration
{
    public function up(): void
    {
        DB::table('modules')->where('page_url', '/art-centres')->update(['module_name' => 'Performance Centres', 'updated_at' => now()]);
    }

    public function down(): void
    {
        DB::table('modules')->where('page_url', '/art-centres')->update(['module_name' => 'Art / Performance Centres', 'updated_at' => now()]);
    }
};
