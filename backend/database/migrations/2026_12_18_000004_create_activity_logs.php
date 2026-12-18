<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * DPDP accountability: activity_logs, an append-only audit trail of who did
 * what (every change made through the API after login, every opening of a
 * record holding personal data, KYC document openings, account erasures).
 * Personal data values are never stored: only field names, record ids, IP.
 * No foreign keys, so entries outlive erased accounts. On PostgreSQL a trigger
 * rejects UPDATE, and DELETE of rows younger than 365 days.
 *
 * Module /activity-logs "Activity Log" under Audit Trail & Logs (Super Admin, Admin).
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('activity_logs')) {
            Schema::create('activity_logs', function (Blueprint $t) {
                $t->id();
                $t->unsignedBigInteger('user_id')->nullable()->index();   // actor
                $t->unsignedSmallInteger('role')->nullable();             // actor's role at the time
                $t->string('event', 20);                                  // created | updated | deleted | viewed | kyc_opened | erased
                $t->string('area', 60)->nullable()->index();              // e.g. artists, engagement-partners, data-requests
                $t->unsignedBigInteger('subject_id')->nullable();
                $t->string('description', 255);
                $t->jsonb('properties')->nullable();                      // field names, status code, route ...
                $t->string('method', 10)->nullable();
                $t->string('route', 191)->nullable();
                $t->string('ip_address', 45)->nullable();
                $t->string('user_agent', 500)->nullable();
                $t->timestamp('created_at')->useCurrent()->index();
                $t->index(['area', 'subject_id']);
            });
        }

        if (DB::getDriverName() === 'pgsql') {
            DB::unprepared(<<<'SQL'
                CREATE OR REPLACE FUNCTION activity_logs_immutable() RETURNS trigger AS $$
                BEGIN
                    IF TG_OP = 'UPDATE' THEN
                        RAISE EXCEPTION 'activity_logs is an append-only audit log';
                    END IF;
                    IF TG_OP = 'DELETE' AND OLD.created_at > now() - interval '365 days' THEN
                        RAISE EXCEPTION 'activity_logs rows must be kept for at least one year';
                    END IF;
                    RETURN OLD;
                END;
                $$ LANGUAGE plpgsql;

                DROP TRIGGER IF EXISTS activity_logs_immutable ON activity_logs;
                CREATE TRIGGER activity_logs_immutable BEFORE UPDATE OR DELETE ON activity_logs
                    FOR EACH ROW EXECUTE FUNCTION activity_logs_immutable();
            SQL);
        }

        if (! DB::table('modules')->where('page_url', '/activity-logs')->exists()) {
            $now = now();
            $parent = DB::table('modules')->where('page_url', '/logs')->value('parent_id');
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => $parent, 'module_name' => 'Activity Log', 'page_url' => '/activity-logs',
                'position' => 2, 'icon_name' => 'bi bi-journal-text', 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
            foreach ([1, 2] as $roleId) {
                DB::table('permissions')->updateOrInsert(
                    ['role_id' => $roleId, 'module_id' => $moduleId],
                    ['can_view' => 1, 'can_create' => 0, 'can_edit' => 0, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
                );
            }
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/activity-logs')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        // activity_logs is an audit log: it is not dropped on rollback.
    }
};
