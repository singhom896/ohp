<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Feedback after the event, from both sides of a booking:
 *   partner: "Did the artist perform on that date?" + rating of the artist (rating / feedback / feedback_at);
 *   artist:  "Did you perform on that date?" + rating of the organiser (artist_*).
 * Yes -> booking completed, No -> booking_status "not_performed" (the partner's answer decides).
 * With no answer within 3 days after the event the booking is completed automatically (completed_by = auto).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('booking_matches', function (Blueprint $t) {
            if (! Schema::hasColumn('booking_matches', 'partner_performed')) {
                $t->boolean('partner_performed')->nullable();
            }
            if (! Schema::hasColumn('booking_matches', 'artist_performed')) {
                $t->boolean('artist_performed')->nullable();
                $t->unsignedTinyInteger('artist_rating')->nullable();
                $t->text('artist_feedback')->nullable();
                $t->timestamp('artist_feedback_at')->nullable();
            }
            if (! Schema::hasColumn('booking_matches', 'completed_by')) {
                $t->string('completed_by', 20)->nullable(); // partner | artist | auto
                $t->timestamp('completed_at')->nullable();
            }
        });
    }

    public function down(): void
    {
        Schema::table('booking_matches', function (Blueprint $t) {
            $t->dropColumn(['partner_performed', 'artist_performed', 'artist_rating', 'artist_feedback', 'artist_feedback_at', 'completed_by', 'completed_at']);
        });
    }
};
