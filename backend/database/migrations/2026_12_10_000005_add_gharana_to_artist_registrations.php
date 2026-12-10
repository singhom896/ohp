<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Individual artist: Gharana (optional). */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasColumn('artist_registrations', 'gharana')) {
            return;
        }
        Schema::table('artist_registrations', function (Blueprint $t) {
            $t->string('gharana', 255)->nullable()->after('teacher_guru');
        });
    }

    public function down(): void
    {
        Schema::table('artist_registrations', function (Blueprint $t) {
            $t->dropColumn('gharana');
        });
    }
};
