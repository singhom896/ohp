<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Post an Opportunity:
 *  - booking_requirements.venue_map_url: Google Maps link of the venue (optional).
 *  - booking_requirement_slots: one opportunity can ask for several artists / groups
 *    ("+ Add Artist / Group"); each row has one or more art forms. A public
 *    opportunity matches artists who fit ANY row.
 *
 * Every existing opportunity becomes one row from its current art form / type /
 * language / count. The old columns on booking_requirements stay, filled from
 * the first row, for lists, reports and older screens.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('booking_requirements', 'venue_map_url')) {
            Schema::table('booking_requirements', fn (Blueprint $t) => $t->string('venue_map_url', 500)->nullable()->after('venue'));
        }

        if (! Schema::hasTable('booking_requirement_slots')) {
            Schema::create('booking_requirement_slots', function (Blueprint $t) {
                $t->id();
                $t->foreignId('requirement_id')->constrained('booking_requirements')->cascadeOnDelete();
                $t->unsignedSmallInteger('position')->default(0);
                $t->jsonb('art_form_ids');
                $t->unsignedSmallInteger('artist_type')->nullable();
                $t->unsignedBigInteger('sub_art_form_id')->nullable();
                $t->unsignedBigInteger('language_id')->nullable();
                $t->unsignedInteger('performers_needed')->nullable();
                $t->timestamps();
                $t->index(['requirement_id', 'position']);
            });
        }

        $now = now();
        DB::table('booking_requirements as r')
            ->whereNotExists(fn ($q) => $q->from('booking_requirement_slots as s')->whereColumn('s.requirement_id', 'r.id'))
            ->whereNotNull('r.art_form_id')
            ->orderBy('r.id')
            ->select(['r.id', 'r.art_form_id', 'r.artist_type', 'r.sub_art_form_id', 'r.language_id', 'r.performers_needed'])
            ->chunk(500, function ($rows) use ($now) {
                DB::table('booking_requirement_slots')->insert($rows->map(fn ($r) => [
                    'requirement_id' => $r->id, 'position' => 0, 'art_form_ids' => json_encode([(int) $r->art_form_id]),
                    'artist_type' => $r->artist_type ?: null, 'sub_art_form_id' => $r->sub_art_form_id ?: null,
                    'language_id' => $r->language_id ?: null, 'performers_needed' => $r->performers_needed ?: null,
                    'created_at' => $now, 'updated_at' => $now,
                ])->all());
            });
    }

    public function down(): void
    {
        Schema::dropIfExists('booking_requirement_slots');
        if (Schema::hasColumn('booking_requirements', 'venue_map_url')) {
            Schema::table('booking_requirements', fn (Blueprint $t) => $t->dropColumn('venue_map_url'));
        }
    }
};
