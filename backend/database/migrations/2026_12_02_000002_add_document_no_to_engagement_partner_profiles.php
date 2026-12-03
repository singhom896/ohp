<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Engagement Partners: supporting document number (Update Profile, required with the document). */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('engagement_partner_profiles', 'document_no')) {
            Schema::table('engagement_partner_profiles', fn (Blueprint $t) => $t->string('document_no', 100)->nullable()->after('document_name'));
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('engagement_partner_profiles', 'document_no')) {
            Schema::table('engagement_partner_profiles', fn (Blueprint $t) => $t->dropColumn('document_no'));
        }
    }
};
