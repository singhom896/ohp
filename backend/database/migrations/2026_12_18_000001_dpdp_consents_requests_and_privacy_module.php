<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * DPDP Act 2023 / DPDP Rules 2025 (Phase 1):
 *
 *  - user_consents: append-only audit log of every consent given or withdrawn
 *    (registration, profile save, public directory toggle). No foreign key to
 *    users on purpose: the log must outlive an erased account. On PostgreSQL a
 *    trigger rejects UPDATE, and DELETE of rows younger than 365 days.
 *  - data_requests: correction and erasure requests of data principals.
 *  - module /privacy-settings "Privacy & Data Settings", viewable by every
 *    active role.
 */
return new class extends Migration
{
    private const ROLES = [1, 2, 3, 5, 6, 7, 8, 11];

    public function up(): void
    {
        if (! Schema::hasTable('user_consents')) {
            Schema::create('user_consents', function (Blueprint $t) {
                $t->id();
                $t->unsignedBigInteger('user_id')->index();
                $t->unsignedSmallInteger('role')->nullable();          // users.role_id at the time
                $t->string('purpose_code', 40);                        // config dpdp.purposes
                $t->string('notice_version', 20);
                $t->boolean('is_granted');                             // true = given, false = withdrawn
                $t->string('source', 40)->nullable();                  // registration | profile_update | privacy_settings | ...
                $t->string('ip_address', 45)->nullable();
                $t->string('user_agent', 500)->nullable();
                $t->timestamps();
                $t->index(['user_id', 'purpose_code', 'id']);
            });
        }

        if (DB::getDriverName() === 'pgsql') {
            DB::unprepared(<<<'SQL'
                CREATE OR REPLACE FUNCTION user_consents_immutable() RETURNS trigger AS $$
                BEGIN
                    IF TG_OP = 'UPDATE' THEN
                        RAISE EXCEPTION 'user_consents is an append-only audit log';
                    END IF;
                    IF TG_OP = 'DELETE' AND OLD.created_at > now() - interval '365 days' THEN
                        RAISE EXCEPTION 'user_consents rows must be kept for at least one year';
                    END IF;
                    RETURN OLD;
                END;
                $$ LANGUAGE plpgsql;

                DROP TRIGGER IF EXISTS user_consents_immutable ON user_consents;
                CREATE TRIGGER user_consents_immutable BEFORE UPDATE OR DELETE ON user_consents
                    FOR EACH ROW EXECUTE FUNCTION user_consents_immutable();
            SQL);
        }

        if (! Schema::hasTable('data_requests')) {
            Schema::create('data_requests', function (Blueprint $t) {
                $t->id();
                $t->unsignedBigInteger('user_id')->index();            // no FK: kept after erasure
                $t->unsignedSmallInteger('role')->nullable();
                $t->string('type', 20);                                // correction | erasure
                $t->jsonb('fields')->nullable();                       // correction: [{field, current, requested}]
                $t->text('details')->nullable();
                $t->string('status', 20)->default('pending');          // pending | in_progress | completed | rejected | withdrawn
                $t->text('resolution')->nullable();
                $t->unsignedBigInteger('resolved_by')->nullable();
                $t->timestamp('resolved_at')->nullable();
                $t->string('ip_address', 45)->nullable();
                $t->string('user_agent', 500)->nullable();
                $t->timestamps();
                $t->index(['status', 'type']);
            });
        }

        if (! DB::table('modules')->where('page_url', '/privacy-settings')->exists()) {
            $now = now();
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'Privacy & Data Settings', 'page_url' => '/privacy-settings',
                'position' => 98, 'icon_name' => 'bi bi-shield-lock', 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
            foreach (self::ROLES as $roleId) {
                DB::table('permissions')->updateOrInsert(
                    ['role_id' => $roleId, 'module_id' => $moduleId],
                    ['can_view' => 1, 'can_create' => 1, 'can_edit' => 1, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
                );
            }
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/privacy-settings')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        Schema::dropIfExists('data_requests');
        // user_consents is an audit log: it is not dropped on rollback.
    }
};
