<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Console menu: Performance Centres becomes the last sub-menu of Data Management. */
return new class extends Migration
{
    public function up(): void
    {
        $parent = DB::table('modules')->where('module_name', 'Data Management')->whereNull('parent_id')->value('module_id');
        if (! $parent) {
            return;
        }
        $position = (int) DB::table('modules')->where('parent_id', $parent)->max('position') + 1;
        DB::table('modules')->where('page_url', '/art-centres')
            ->update(['parent_id' => $parent, 'position' => $position, 'updated_at' => now()]);
    }

    public function down(): void
    {
        DB::table('modules')->where('page_url', '/art-centres')
            ->update(['parent_id' => null, 'position' => 10, 'updated_at' => now()]);
    }
};
