<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Opportunities remember when their contact email / mobile were OTP-verified, so
 * a draft saved with verified contacts can be published later without a new OTP
 * (as long as the email / mobile are unchanged).
 */
return new class extends Migration
{
    private const COLUMNS = ['contact_email_verified_at', 'contact_mobile_verified_at'];

    public function up(): void
    {
        Schema::table('booking_requirements', function (Blueprint $t) {
            foreach (self::COLUMNS as $c) {
                if (! Schema::hasColumn('booking_requirements', $c)) {
                    $t->timestamp($c)->nullable();
                }
            }
        });

        // Published opportunities were verified when they were posted.
        DB::table('booking_requirements')->where('status', '!=', 'draft')->update([
            'contact_email_verified_at' => DB::raw('COALESCE(contact_email_verified_at, updated_at)'),
            'contact_mobile_verified_at' => DB::raw('COALESCE(contact_mobile_verified_at, updated_at)'),
        ]);
    }

    public function down(): void
    {
        Schema::table('booking_requirements', function (Blueprint $t) {
            $t->dropColumn(array_values(array_filter(self::COLUMNS, fn ($c) => Schema::hasColumn('booking_requirements', $c))));
        });
    }
};
