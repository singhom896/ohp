<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Engagement Partners: optional social media handles / URLs (registration + Update Profile). */
return new class extends Migration
{
    private const COLUMNS = ['facebook', 'instagram', 'twitter', 'youtube'];

    public function up(): void
    {
        Schema::table('engagement_partner_profiles', function (Blueprint $t) {
            foreach (self::COLUMNS as $c) {
                if (! Schema::hasColumn('engagement_partner_profiles', $c)) {
                    $t->string($c, 255)->nullable()->after('website');
                }
            }
        });
    }

    public function down(): void
    {
        Schema::table('engagement_partner_profiles', function (Blueprint $t) {
            $t->dropColumn(array_values(array_filter(self::COLUMNS, fn ($c) => Schema::hasColumn('engagement_partner_profiles', $c))));
        });
    }
};
