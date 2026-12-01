<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** My Calendar: days on which an artist / group / organisation can (or cannot) perform. Module "/calendar". */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('artist_availabilities')) {
            Schema::create('artist_availabilities', function (Blueprint $t) {
                $t->id();
                $t->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $t->date('day');
                $t->string('status', 12);            // available | unavailable (no row = not set)
                $t->string('note', 200)->nullable(); // private to the artist
                $t->timestamps();
                $t->unique(['user_id', 'day']);
            });
        }

        if (DB::table('modules')->where('page_url', '/calendar')->exists()) {
            return;
        }
        $now = now();
        $moduleId = (int) DB::table('modules')->max('module_id') + 1;
        DB::table('modules')->insert([
            'module_id' => $moduleId, 'parent_id' => null, 'module_name' => 'My Calendar', 'page_url' => '/calendar',
            'position' => 5, 'icon_name' => 'bi bi-calendar3', 'active' => 1, 'created_by' => 1, 'created_at' => $now, 'updated_at' => $now,
        ]);
        foreach ([5, 6, 7] as $role) {
            DB::table('permissions')->insert([
                'role_id' => $role, 'module_id' => $moduleId, 'can_view' => 1, 'can_create' => 0, 'can_edit' => 1, 'can_delete' => 0,
                'created_at' => $now, 'updated_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/calendar')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        Schema::dropIfExists('artist_availabilities');
    }
};
