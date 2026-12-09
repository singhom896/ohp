<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Transfer of an artist profile from one Zonal Cultural Centre to another (Dec 2026).
 *
 *  - zcc_transfers          a ZCC official asks another ZCC to take over an artist. The
 *                           artist stays with the current ZCC until the receiving ZCC
 *                           accepts; a rejected or cancelled request changes nothing.
 *                           status: pending | accepted | rejected | cancelled
 *  - users.assigned_zcc_id  set when a transfer is accepted: from then on only that ZCC
 *                           manages the artist, whatever the State / UT (App\Support\ZccScope).
 *  - Console module /zcc-transfers  under Artist Management (ZCC: request / decide; Admin: view)
 */
return new class extends Migration
{
    public function up(): void
    {
        $now = now();

        if (! Schema::hasColumn('users', 'assigned_zcc_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->foreignId('assigned_zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
            });
        }

        if (! Schema::hasTable('zcc_transfers')) {
            Schema::create('zcc_transfers', function (Blueprint $t) {
                $t->id();
                $t->foreignId('user_id')->constrained('users')->cascadeOnDelete();          // the artist
                $t->foreignId('from_zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
                $t->foreignId('to_zcc_id')->constrained('zonal_cultural_centres')->cascadeOnDelete();
                $t->string('status', 20)->default('pending');
                $t->text('reason');
                $t->unsignedBigInteger('requested_by');
                $t->unsignedBigInteger('decided_by')->nullable();
                $t->timestamp('decided_at')->nullable();
                $t->text('decision_remarks')->nullable();
                $t->timestamps();
                $t->index(['to_zcc_id', 'status']);
                $t->index(['from_zcc_id', 'status']);
                $t->index(['user_id', 'status']);
            });
        }

        $moduleId = DB::table('modules')->where('page_url', '/zcc-transfers')->value('module_id');
        if (! $moduleId) {
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => 33, 'module_name' => 'ZCC Transfers', 'page_url' => '/zcc-transfers',
                'position' => 6, 'icon_name' => 'bi bi-arrow-left-right', 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
        }
        // role => [view, create, edit, delete]
        foreach ([1 => [1, 0, 0, 0], 2 => [1, 0, 0, 0], 8 => [1, 1, 1, 0]] as $roleId => [$v, $c, $e, $d]) {
            DB::table('permissions')->updateOrInsert(
                ['role_id' => $roleId, 'module_id' => $moduleId],
                ['can_view' => $v, 'can_create' => $c, 'can_edit' => $e, 'can_delete' => $d, 'created_at' => $now, 'updated_at' => $now],
            );
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/zcc-transfers')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        Schema::dropIfExists('zcc_transfers');
        if (Schema::hasColumn('users', 'assigned_zcc_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->dropConstrainedForeignId('assigned_zcc_id');
            });
        }
    }
};
