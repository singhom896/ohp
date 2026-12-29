<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Zonal Cultural Centre (8) and Cultural Centre (12) accounts can post opportunities too.
 *
 * They get the same modules an Engagement Partner uses to post and fill one:
 *   My Opportunities (/requirements)   view, create, edit, delete
 *   Search Artists   (/find-artists)   view, edit (send engagement requests, shortlist)
 * plus view on the parent menus ("Engagements", "Find Artists"), because the sidebar hides a
 * child whose parent the role cannot view. Engagement Requests, Bookings & History and
 * Shortlisted Artists stay Engagement Partner only.
 *
 * Modules are found by page_url / name: ids differ between databases.
 */
return new class extends Migration
{
    private const ROLES = [8, 12];

    /** page_url => [view, create, edit, delete] */
    private const MODULES = [
        '/requirements' => [1, 1, 1, 1],
        '/find-artists' => [1, 0, 1, 0],
    ];

    public function up(): void
    {
        $now = now();
        foreach (self::MODULES as $url => [$view, $create, $edit, $delete]) {
            $module = DB::table('modules')->where('page_url', $url)->first(['module_id', 'parent_id']);
            if (! $module) {
                continue;
            }
            foreach (self::ROLES as $roleId) {
                DB::table('permissions')->updateOrInsert(
                    ['role_id' => $roleId, 'module_id' => $module->module_id],
                    ['can_view' => $view, 'can_create' => $create, 'can_edit' => $edit, 'can_delete' => $delete, 'created_at' => $now, 'updated_at' => $now],
                );
                if ($module->parent_id) {
                    $parent = DB::table('permissions')->where('role_id', $roleId)->where('module_id', $module->parent_id)->first();
                    if (! $parent) {
                        DB::table('permissions')->insert([
                            'role_id' => $roleId, 'module_id' => $module->parent_id,
                            'can_view' => 1, 'can_create' => 0, 'can_edit' => 0, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now,
                        ]);
                    }
                }
            }
        }
    }

    public function down(): void
    {
        $modules = DB::table('modules')->whereIn('page_url', array_keys(self::MODULES))->get(['module_id', 'parent_id']);
        $ids = $modules->pluck('module_id')->merge($modules->pluck('parent_id')->filter())->unique()->all();
        DB::table('permissions')->whereIn('role_id', self::ROLES)->whereIn('module_id', $ids)->delete();
    }
};
