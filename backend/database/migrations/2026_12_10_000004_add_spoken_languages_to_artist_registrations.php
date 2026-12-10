<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Individual artist: languages spoken (art_languages ids, comma separated like language_id). */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasColumn('artist_registrations', 'spoken_language_id')) {
            return;
        }
        Schema::table('artist_registrations', function (Blueprint $t) {
            $t->string('spoken_language_id', 500)->nullable()->after('language_id');
        });
    }

    public function down(): void
    {
        Schema::table('artist_registrations', function (Blueprint $t) {
            $t->dropColumn('spoken_language_id');
        });
    }
};
