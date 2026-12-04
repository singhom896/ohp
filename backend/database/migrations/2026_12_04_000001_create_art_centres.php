<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Art / Performance Centres (Dec 2026).
 *
 *  - art_centres   auditoriums, open-air theatres, rehearsal spaces, galleries ...
 *                  where artists can perform / practise. A ZCC official adds and
 *                  manages the centres in the member States / UTs of the own ZCC
 *                  (App\Support\ZccScope); the Ministry / Admin manage all.
 *  - Console module /art-centres         (manage: Admin, Ministry, Department, ZCC)
 *  - Artist module  /performance-centres (view the active centres: artist roles)
 */
return new class extends Migration
{
    public function up(): void
    {
        $now = now();

        if (! Schema::hasTable('art_centres')) {
            Schema::create('art_centres', function (Blueprint $t) {
                $t->id();
                $t->string('name', 200);
                $t->string('centre_type', 60);
                $t->unsignedBigInteger('state_id');   // states.id
                $t->unsignedBigInteger('district_id')->nullable(); // districts.id
                $t->string('city', 100)->nullable();
                $t->string('address', 500);
                $t->string('pincode', 6)->nullable();
                $t->unsignedInteger('capacity')->nullable(); // seats / audience
                $t->text('facilities')->nullable();
                $t->text('description')->nullable();
                $t->string('contact_person', 150)->nullable();
                $t->string('contact_mobile', 10)->nullable();
                $t->string('contact_email', 191)->nullable();
                $t->string('map_url', 2048)->nullable();
                $t->string('photo', 255)->nullable();
                // ZCC that added the centre (null = Ministry / Admin).
                $t->foreignId('zcc_id')->nullable()->constrained('zonal_cultural_centres')->nullOnDelete();
                $t->smallInteger('status')->default(1);
                $t->unsignedBigInteger('created_by')->nullable();
                $t->unsignedBigInteger('updated_by')->nullable();
                $t->timestamps();
                $t->index(['state_id', 'status']);
            });
        }

        $full = [1, 1, 1, 1];
        $this->module('/art-centres', 'Art / Performance Centres', 'bi bi-building', 10, null,
            [1 => $full, 2 => $full, 3 => $full, 4 => $full, 8 => $full], $now);
        $view = [1, 0, 0, 0];
        $this->module('/performance-centres', 'Art & Performance Centres', 'bi bi-building', 10, null,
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
        foreach (['/art-centres', '/performance-centres'] as $url) {
            $moduleId = DB::table('modules')->where('page_url', $url)->value('module_id');
            if ($moduleId) {
                DB::table('permissions')->where('module_id', $moduleId)->delete();
                DB::table('modules')->where('module_id', $moduleId)->delete();
            }
        }
        Schema::dropIfExists('art_centres');
    }
};
