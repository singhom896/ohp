<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** A physical performance is held at one of the ZCC's Performance Centres (venue keeps the centre's name and address). */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasColumn('artist_performance_calls', 'art_centre_id')) {
            return;
        }
        Schema::table('artist_performance_calls', function (Blueprint $t) {
            $t->foreignId('art_centre_id')->nullable()->after('scheduled_at')->constrained('art_centres')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('artist_performance_calls', function (Blueprint $t) {
            $t->dropConstrainedForeignId('art_centre_id');
        });
    }
};
