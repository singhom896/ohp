<?php

use App\Support\SocialLinks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Artist social media links are added like an Engagement Partner's: platform
 * (Facebook, Instagram, X, YouTube, ...) + handle or link. Existing rows get
 * their platform from the link's host ("other" when not recognised).
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('artist_social_links', 'platform')) {
            Schema::table('artist_social_links', fn (Blueprint $t) => $t->string('platform', 30)->nullable()->after('registration_id'));
        }

        DB::table('artist_social_links')->whereNull('platform')->orderBy('id')->chunkById(200, function ($rows) {
            foreach ($rows as $row) {
                DB::table('artist_social_links')->where('id', $row->id)->update(['platform' => SocialLinks::detect((string) $row->social_link)]);
            }
        });
    }

    public function down(): void
    {
        if (Schema::hasColumn('artist_social_links', 'platform')) {
            Schema::table('artist_social_links', fn (Blueprint $t) => $t->dropColumn('platform'));
        }
    }
};
