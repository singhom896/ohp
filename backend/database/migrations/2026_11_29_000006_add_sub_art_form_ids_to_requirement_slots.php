<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Post an Opportunity: each artist / group row can ask for several sub
 * categories (e.g. Classical Dance → Kathak, Odissi), not just one
 * specialisation. Existing sub_art_form_id values are copied over; the old
 * column stays, filled with the first sub category, for older screens.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('booking_requirement_slots', 'sub_art_form_ids')) {
            Schema::table('booking_requirement_slots', fn (Blueprint $t) => $t->jsonb('sub_art_form_ids')->nullable()->after('art_form_ids'));
        }
        DB::statement("UPDATE booking_requirement_slots SET sub_art_form_ids = jsonb_build_array(sub_art_form_id) WHERE sub_art_form_id IS NOT NULL AND sub_art_form_ids IS NULL");
    }

    public function down(): void
    {
        if (Schema::hasColumn('booking_requirement_slots', 'sub_art_form_ids')) {
            Schema::table('booking_requirement_slots', fn (Blueprint $t) => $t->dropColumn('sub_art_form_ids'));
        }
    }
};
