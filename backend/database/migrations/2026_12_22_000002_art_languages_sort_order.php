<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** Lists languages in the order of the Bhashini translation widget. */
return new class extends Migration
{
    private const ORDER = [
        'en', 'as', 'bn', 'brx', 'doi', 'kok', 'gu', 'hi', 'kn', 'ks', 'mai', 'ml',
        'mni', 'mr', 'ne', 'or', 'pa', 'sa', 'sat', 'sd', 'ta', 'te', 'ur',
    ];

    public function up(): void
    {
        if (! Schema::hasColumn('art_languages', 'sort_order')) {
            Schema::table('art_languages', function (Blueprint $t) {
                $t->integer('sort_order')->nullable()->after('iso_code');
            });
        }

        foreach (self::ORDER as $i => $iso) {
            DB::table('art_languages')->where('iso_code', $iso)->update(['sort_order' => $i + 1]);
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('art_languages', 'sort_order')) {
            Schema::table('art_languages', fn (Blueprint $t) => $t->dropColumn('sort_order'));
        }
    }
};
