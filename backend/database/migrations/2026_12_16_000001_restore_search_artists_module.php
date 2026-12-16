<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Engagement Partners: "Search Artists" (/find-artists) is its own sidebar item
 * again, right after My Opportunities, instead of a tab on that page.
 */
return new class extends Migration
{
    private const PARTNER = 11;

    public function up(): void
    {
        if (DB::table('modules')->where('page_url', '/find-artists')->exists()) {
            return;
        }
        $now = now();
        DB::transaction(function () use ($now) {
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'Search Artists', 'page_url' => '/find-artists',
                'position' => 4, 'icon_name' => 'bi bi-search', 'active' => 1, 'created_by' => 1, 'created_at' => $now, 'updated_at' => $now,
            ]);
            DB::table('permissions')->insert([
                'role_id' => self::PARTNER, 'module_id' => $moduleId,
                'can_view' => 1, 'can_create' => 0, 'can_edit' => 1, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now,
            ]);
        });
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/find-artists')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
    }
};
