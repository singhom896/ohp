<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Portal review changes (Dec 2026):
 *
 *  - zonal_cultural_centres.building_photo   photo of the ZCC building (ZCC master); each
 *                                            ZCC sees its own on the dashboard.
 *  - users.registration_rejections           how often the registration was rejected by a ZCC
 *    users.resubmit_after                    a rejected artist can resubmit after this date (1 year)
 *    users.registration_blocked_at           set on the 3rd rejection: permanently blocked
 *    (App\Support\RegistrationAttempts)
 *  - id_proof_type on the three artist detail tables (Voter ID / Driving Licence /
 *    Passport / PAN Card); the document itself is the existing identity_document column.
 *  - announcements                           "What's New" on the home page, posted by the
 *                                            Ministry / Admin and by each ZCC.
 *  - Console modules: /announcements (What's New), /zcc-master (Zonal Cultural Centres).
 */
return new class extends Migration
{
    public function up(): void
    {
        $now = now();

        if (! Schema::hasColumn('zonal_cultural_centres', 'building_photo')) {
            Schema::table('zonal_cultural_centres', function (Blueprint $t) {
                $t->string('building_photo', 255)->nullable()->after('contact_email');
            });
        }

        if (! Schema::hasColumn('users', 'registration_rejections')) {
            Schema::table('users', function (Blueprint $t) {
                $t->unsignedSmallInteger('registration_rejections')->default(0);
                $t->timestamp('resubmit_after')->nullable();
                $t->timestamp('registration_blocked_at')->nullable();
            });
            // Count earlier rejections. No lock period is applied retroactively.
            DB::statement('UPDATE users SET registration_rejections = (
                SELECT COUNT(*) FROM artist_status_histories h WHERE h.user_id = users.id AND h.new_status = 2
            ) WHERE role_id IN (5, 6, 7)');
        }

        foreach (['artist_registrations', 'artist_group_details', 'artist_institution_details'] as $table) {
            if (! Schema::hasColumn($table, 'id_proof_type')) {
                Schema::table($table, function (Blueprint $t) {
                    $t->string('id_proof_type', 30)->nullable();
                });
            }
        }

        if (! Schema::hasTable('announcements')) {
            Schema::create('announcements', function (Blueprint $t) {
                $t->id();
                $t->string('title', 255);
                $t->text('body')->nullable();
                $t->string('link_url', 2048)->nullable();
                $t->string('attachment', 255)->nullable();
                // Posted by a ZCC (null = Ministry / Admin).
                $t->foreignId('zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
                $t->date('publish_from');
                $t->date('publish_to')->nullable();
                $t->smallInteger('status')->default(1);
                $t->unsignedBigInteger('created_by')->nullable();
                $t->unsignedBigInteger('updated_by')->nullable();
                $t->timestamps();
                $t->index(['status', 'publish_from']);
            });
        }

        // ---- Console modules ------------------------------------------------
        $full = [1, 1, 1, 1];
        $this->module('/announcements', "What's New", 'bi bi-megaphone', 9, null,
            [1 => $full, 2 => $full, 3 => $full, 4 => $full, 8 => $full], $now);
        $this->module('/zcc-master', 'Zonal Cultural Centres', 'bi bi-bank', 8, 2,
            [1 => [1, 0, 1, 0], 2 => [1, 0, 1, 0]], $now);
    }

    /** @param array<int, array{0:int,1:int,2:int,3:int}> $perms role => [view, create, edit, delete] */
    private function module(string $url, string $name, string $icon, int $position, ?int $parent, array $perms, $now): void
    {
        $moduleId = DB::table('modules')->where('page_url', $url)->value('module_id');
        if (! $moduleId) {
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => $parent, 'module_name' => $name, 'page_url' => $url,
                'position' => $position, 'icon_name' => $icon, 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
        }
        foreach ($perms as $roleId => [$v, $c, $e, $d]) {
            DB::table('permissions')->updateOrInsert(
                ['role_id' => $roleId, 'module_id' => $moduleId],
                ['can_view' => $v, 'can_create' => $c, 'can_edit' => $e, 'can_delete' => $d, 'created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        foreach (['/announcements', '/zcc-master'] as $url) {
            $moduleId = DB::table('modules')->where('page_url', $url)->value('module_id');
            if ($moduleId) {
                DB::table('permissions')->where('module_id', $moduleId)->delete();
                DB::table('modules')->where('module_id', $moduleId)->delete();
            }
        }
        Schema::dropIfExists('announcements');
        foreach (['artist_registrations', 'artist_group_details', 'artist_institution_details'] as $table) {
            if (Schema::hasColumn($table, 'id_proof_type')) {
                Schema::table($table, fn (Blueprint $t) => $t->dropColumn('id_proof_type'));
            }
        }
        if (Schema::hasColumn('users', 'registration_rejections')) {
            Schema::table('users', fn (Blueprint $t) => $t->dropColumn(['registration_rejections', 'resubmit_after', 'registration_blocked_at']));
        }
        if (Schema::hasColumn('zonal_cultural_centres', 'building_photo')) {
            Schema::table('zonal_cultural_centres', fn (Blueprint $t) => $t->dropColumn('building_photo'));
        }
    }
};
