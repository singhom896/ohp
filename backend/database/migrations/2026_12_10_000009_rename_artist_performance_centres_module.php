<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Artist menu: "Art & Performance Centres" is now "Performance Centres" (/performance-centres). */
return new class extends Migration
{
    public function up(): void
    {
        DB::table('modules')->where('page_url', '/performance-centres')->update(['module_name' => 'Performance Centres']);
    }

    public function down(): void
    {
        DB::table('modules')->where('page_url', '/performance-centres')->update(['module_name' => 'Art & Performance Centres']);
    }
};
