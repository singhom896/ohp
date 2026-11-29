<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Engagement Partners: the "Organisation Profile" sidebar module (/partner-profile)
 * is merged into Update Profile (/partner/profile, Topbar menu), which every
 * partner may open. Only the module and its permission rows go;
 * engagement_partner_profiles and users data are untouched.
 */
return new class extends Migration
{
    private const PARTNER = 11;

    public function up(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/partner-profile')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
    }

    public function down(): void
    {
        if (DB::table('modules')->where('page_url', '/partner-profile')->exists()) {
            return;
        }
        $now = now();
        $moduleId = (int) DB::table('modules')->max('module_id') + 1;
        DB::table('modules')->insert([
            'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'Organisation Profile', 'page_url' => '/partner-profile',
            'position' => 2, 'icon_name' => 'bi bi-building-gear', 'active' => 1, 'created_by' => 1,
            'created_at' => $now, 'updated_at' => $now,
        ]);
        DB::table('permissions')->insert([
            'role_id' => self::PARTNER, 'module_id' => $moduleId,
            'can_view' => 1, 'can_create' => 0, 'can_edit' => 1, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now,
        ]);
    }
};
