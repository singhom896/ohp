<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * An Individual Artist (role 5) can create Artist Groups (role 6) and manage
 * them from the same login ("switch account"):
 *  - users.owner_user_id: the individual artist who owns a group account.
 *    Owned accounts have no login of their own (login skips them).
 *  - users.email becomes nullable: an owned group has no login email.
 *  - module /my-groups "My Artist Groups" for Individual Artists.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('users', 'owner_user_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->unsignedBigInteger('owner_user_id')->nullable()->index();
                $t->foreign('owner_user_id')->references('id')->on('users')->nullOnDelete();
            });
        }
        DB::statement('ALTER TABLE users ALTER COLUMN email DROP NOT NULL');

        if (! DB::table('modules')->where('page_url', '/my-groups')->exists()) {
            $now = now();
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'My Artist Groups', 'page_url' => '/my-groups',
                'position' => 2, 'icon_name' => 'bi bi-people', 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
            DB::table('permissions')->updateOrInsert(
                ['role_id' => 5, 'module_id' => $moduleId],
                ['can_view' => 1, 'can_create' => 1, 'can_edit' => 0, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/my-groups')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        if (Schema::hasColumn('users', 'owner_user_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->dropForeign(['owner_user_id']);
                $t->dropColumn('owner_user_id');
            });
        }
        // email stays nullable: owned group accounts may have no email.
    }
};
