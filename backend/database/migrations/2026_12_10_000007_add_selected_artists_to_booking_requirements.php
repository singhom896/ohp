<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Invite-only opportunities: the partner picks up to 5 preferred artists in the
 * Post Opportunity form (comma-separated user ids). They are sent the
 * engagement request (email + SMS) when the opportunity is published.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('booking_requirements', 'selected_artist_ids')) {
            Schema::table('booking_requirements', function (Blueprint $table) {
                $table->string('selected_artist_ids', 255)->nullable()->after('visibility');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('booking_requirements', 'selected_artist_ids')) {
            Schema::table('booking_requirements', function (Blueprint $table) {
                $table->dropColumn('selected_artist_ids');
            });
        }
    }
};
