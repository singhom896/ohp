<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Artist "My Application > History" starts at registration: profile saves made
 * before the first approval (draft / pending / changes requested) are logged as
 * artist_profile_revision_events without an update request (revision_id null).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('artist_profile_revision_events', function (Blueprint $t) {
            $t->unsignedBigInteger('revision_id')->nullable()->change();
        });
    }

    public function down(): void
    {
        \Illuminate\Support\Facades\DB::table('artist_profile_revision_events')->whereNull('revision_id')->delete();
        Schema::table('artist_profile_revision_events', function (Blueprint $t) {
            $t->unsignedBigInteger('revision_id')->nullable(false)->change();
        });
    }
};
