<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Two modules were called "Workshops" and two "Performance Centres" (one for the
 * Admin / ZCC that manages them, one for artists who browse them), which was
 * confusing on the Permissions screen. Matched by page_url.
 */
return new class extends Migration
{
    private const NAMES = [
        '/workshops'           => ['Workshops', 'Manage Workshops'],
        '/upcoming-workshops'  => ['Workshops', 'Upcoming Workshops'],
        '/art-centres'         => ['Performance Centres', 'Manage Performance Centres'],
        '/performance-centres' => ['Performance Centres', 'Browse Performance Centres'],
    ];

    public function up(): void
    {
        foreach (self::NAMES as $url => [, $new]) {
            DB::table('modules')->where('page_url', $url)->update(['module_name' => $new, 'updated_at' => now()]);
        }
    }

    public function down(): void
    {
        foreach (self::NAMES as $url => [$old]) {
            DB::table('modules')->where('page_url', $url)->update(['module_name' => $old, 'updated_at' => now()]);
        }
    }
};
