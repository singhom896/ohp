<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Individual artists can choose several Sub Art Forms: artist_registrations.subgenre_ids
 * holds them as comma-separated ids. subgenre_id keeps the first one, so queries that read a
 * single sub art form (imports, exports, reports) keep working.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('artist_registrations', 'subgenre_ids')) {
            Schema::table('artist_registrations', function (Blueprint $t) {
                $t->string('subgenre_ids', 500)->nullable()->after('subgenre_id');
            });
        }
        DB::table('artist_registrations')->whereNotNull('subgenre_id')->whereNull('subgenre_ids')
            ->update(['subgenre_ids' => DB::raw('CAST(subgenre_id AS VARCHAR)')]);
    }

    public function down(): void
    {
        if (Schema::hasColumn('artist_registrations', 'subgenre_ids')) {
            Schema::table('artist_registrations', fn (Blueprint $t) => $t->dropColumn('subgenre_ids'));
        }
    }
};
