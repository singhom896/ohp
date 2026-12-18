<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * New role 12 "Cultural Centre" for the CCRT, Kalakshetra, NSD and SNA accounts,
 * which were role 8 (Zonal Cultural Centre) linked to an "institution" centre.
 * They work exactly as before: App\Support\ZccScope::ROLES = [8, 12] everywhere a
 * ZCC account is checked, and role 12 gets a copy of every role 8 permission.
 */
return new class extends Migration
{
    private const ZCC = 8;
    private const CC = 12;

    public function up(): void
    {
        $now = now();
        $zccRole = DB::table('roles')->where('role_id', self::ZCC)->first();

        if (! DB::table('roles')->where('role_id', self::CC)->exists()) {
            DB::table('roles')->insert([
                'id' => self::CC, 'role_id' => self::CC, 'name' => 'Cultural Centre', 'active' => 1,
                'two_factor_login' => $zccRole->two_factor_login ?? false,
                'created_at' => $now, 'updated_at' => $now,
            ]);
            if (DB::getDriverName() === 'pgsql') {
                DB::statement("SELECT setval(pg_get_serial_sequence('roles', 'id'), (SELECT MAX(id) FROM roles))");
            }
        }

        // Same module permissions as the ZCC role (permissions.role_id = roles.id).
        $ccRoleId = (int) DB::table('roles')->where('role_id', self::CC)->value('id');
        foreach (DB::table('permissions')->where('role_id', (int) $zccRole->id)->get() as $p) {
            DB::table('permissions')->updateOrInsert(
                ['role_id' => $ccRoleId, 'module_id' => $p->module_id],
                ['can_view' => $p->can_view, 'can_create' => $p->can_create, 'can_edit' => $p->can_edit, 'can_delete' => $p->can_delete,
                    'can_view_column' => $p->can_view_column, 'created_at' => $now, 'updated_at' => $now],
            );
        }

        // CCRT, Kalakshetra, NSD, SNA accounts move to the new role.
        $institutions = DB::table('zonal_cultural_centres')->where('kind', 'institution')->pluck('id');
        DB::table('users')->where('role_id', self::ZCC)->whereIn('zcc_id', $institutions)
            ->update(['role_id' => self::CC, 'updated_at' => $now]);
    }

    public function down(): void
    {
        DB::table('users')->where('role_id', self::CC)->update(['role_id' => self::ZCC, 'updated_at' => now()]);
        $ccRoleId = DB::table('roles')->where('role_id', self::CC)->value('id');
        if ($ccRoleId) {
            DB::table('permissions')->where('role_id', $ccRoleId)->delete();
            DB::table('roles')->where('id', $ccRoleId)->delete();
        }
    }
};
