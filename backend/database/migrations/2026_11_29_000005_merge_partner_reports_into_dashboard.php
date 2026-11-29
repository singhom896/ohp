<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Engagement Partners: "Reports" (/partner-reports) is shown on the partner
 * dashboard, so its sidebar module and permission rows go. GET /partner/reports
 * now uses the /dashboard permission. No data is touched.
 */
return new class extends Migration
{
    private const PARTNER = 11;

    public function up(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/partner-reports')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
    }

    public function down(): void
    {
        if (DB::table('modules')->where('page_url', '/partner-reports')->exists()) {
            return;
        }
        $now = now();
        $moduleId = (int) DB::table('modules')->max('module_id') + 1;
        DB::table('modules')->insert([
            'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'Reports', 'page_url' => '/partner-reports',
            'position' => 8, 'icon_name' => 'bi bi-bar-chart-line', 'active' => 1, 'created_by' => 1, 'created_at' => $now, 'updated_at' => $now,
        ]);
        DB::table('permissions')->insert([
            'role_id' => self::PARTNER, 'module_id' => $moduleId,
            'can_view' => 1, 'can_create' => 0, 'can_edit' => 0, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now,
        ]);
    }
};
