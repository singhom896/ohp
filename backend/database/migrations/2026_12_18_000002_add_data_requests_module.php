<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * DPDP: module /data-requests "Data Requests (DPDP)" under Artist Management,
 * where Admins and ZCC Nodal Officers handle correction / erasure requests.
 */
return new class extends Migration
{
    private const ROLES = [1, 2, 8];

    public function up(): void
    {
        if (DB::table('modules')->where('page_url', '/data-requests')->exists()) {
            return;
        }
        $now = now();
        $parent = DB::table('modules')->where('page_url', '/profile-updates')->value('parent_id');
        $moduleId = (int) DB::table('modules')->max('module_id') + 1;
        DB::table('modules')->insert([
            'module_id' => $moduleId, 'parent_id' => $parent, 'module_name' => 'Data Requests (DPDP)', 'page_url' => '/data-requests',
            'position' => 7, 'icon_name' => 'bi bi-shield-exclamation', 'active' => 1, 'created_by' => 1,
            'created_at' => $now, 'updated_at' => $now,
        ]);
        foreach (self::ROLES as $roleId) {
            DB::table('permissions')->updateOrInsert(
                ['role_id' => $roleId, 'module_id' => $moduleId],
                ['can_view' => 1, 'can_create' => 0, 'can_edit' => 1, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/data-requests')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
    }
};
