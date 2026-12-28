<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Artist Organisations (role 7) can add verified Individual Artists as members,
 * like Artist Groups (role 6). Both use the /group-members module, so its menu
 * name becomes "Members".
 */
return new class extends Migration
{
    private const ORGANISATION = 7;

    public function up(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/group-members')->value('module_id');
        if (! $moduleId) {
            return;
        }
        $now = now();
        DB::table('modules')->where('module_id', $moduleId)->update(['module_name' => 'Members', 'updated_at' => $now]);
        DB::table('permissions')->updateOrInsert(
            ['role_id' => self::ORGANISATION, 'module_id' => $moduleId],
            ['can_view' => 1, 'can_create' => 1, 'can_edit' => 1, 'can_delete' => 1, 'created_at' => $now, 'updated_at' => $now],
        );
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/group-members')->value('module_id');
        if (! $moduleId) {
            return;
        }
        DB::table('permissions')->where('role_id', self::ORGANISATION)->where('module_id', $moduleId)->delete();
        DB::table('modules')->where('module_id', $moduleId)->update(['module_name' => 'Group Members', 'updated_at' => now()]);
    }
};
