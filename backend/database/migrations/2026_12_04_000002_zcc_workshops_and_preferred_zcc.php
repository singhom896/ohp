<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * ZCC workshops and the artist's choice of ZCC (Dec 2026).
 *
 *  - users.preferred_zcc_id   an artist whose State / UT belongs to several ZCCs picks
 *                             one of them in My Profile; only that ZCC reviews the
 *                             artist (App\Support\ZccScope). Null = every ZCC of the State.
 *  - workshops                a ZCC announces workshops for artists in its member
 *                             States / UTs: venue, start / end date and time, art forms.
 *  - Console module /workshops            (manage: Admin, Ministry, Department, ZCC)
 *  - Artist module  /upcoming-workshops     (view upcoming workshops: artist roles)
 */
return new class extends Migration
{
    public function up(): void
    {
        $now = now();

        if (! Schema::hasColumn('users', 'preferred_zcc_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->foreignId('preferred_zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
            });
        }

        if (! Schema::hasTable('workshops')) {
            Schema::create('workshops', function (Blueprint $t) {
                $t->id();
                $t->string('title', 255);
                $t->text('description')->nullable();
                $t->string('art_form_ids', 1000);              // art_forms.id, comma separated
                $t->unsignedBigInteger('state_id');            // states.id
                $t->unsignedBigInteger('district_id')->nullable();
                $t->string('venue', 500);
                $t->string('map_url', 2048)->nullable();
                $t->dateTime('starts_at');
                $t->dateTime('ends_at');
                $t->unsignedInteger('seats')->nullable();
                $t->string('contact_person', 150)->nullable();
                $t->string('contact_mobile', 10)->nullable();
                $t->string('contact_email', 191)->nullable();
                $t->string('attachment', 255)->nullable();     // brochure / poster
                $t->foreignId('zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
                $t->smallInteger('status')->default(1);
                $t->unsignedBigInteger('created_by')->nullable();
                $t->unsignedBigInteger('updated_by')->nullable();
                $t->timestamps();
                $t->index(['state_id', 'status', 'ends_at']);
            });
        }

        $full = [1, 1, 1, 1];
        $this->module('/workshops', 'Workshops', 'bi bi-easel', 11, null,
            [1 => $full, 2 => $full, 3 => $full, 4 => $full, 8 => $full], $now);
        $view = [1, 0, 0, 0];
        $this->module('/upcoming-workshops', 'Workshops', 'bi bi-easel', 11, null,
            [5 => $view, 6 => $view, 7 => $view], $now);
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
        foreach (['/workshops', '/upcoming-workshops'] as $url) {
            $moduleId = DB::table('modules')->where('page_url', $url)->value('module_id');
            if ($moduleId) {
                DB::table('permissions')->where('module_id', $moduleId)->delete();
                DB::table('modules')->where('module_id', $moduleId)->delete();
            }
        }
        Schema::dropIfExists('workshops');
        if (Schema::hasColumn('users', 'preferred_zcc_id')) {
            Schema::table('users', function (Blueprint $t) {
                $t->dropConstrainedForeignId('preferred_zcc_id');
            });
        }
    }
};
