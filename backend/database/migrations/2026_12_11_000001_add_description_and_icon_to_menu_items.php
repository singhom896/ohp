<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Header mega menu text, managed in Administration -> Menus.
 *
 *   menu_items.description  one line shown under a child menu's title in the header drop-down
 *   menu_items.icon         Bootstrap Icons class shown beside it, e.g. "bi-images"
 *
 * Existing child menus get the text the website showed until now (it was fixed in the code),
 * matched by URL, so the header looks the same after the change.
 */
return new class extends Migration
{
    private const CURRENT = [
        '/about-us'           => ['bi-stars', 'Our mission and how the portal works'],
        '/content/about-zcc'  => ['bi-geo-alt', 'The seven centres that verify artists'],
        '/workshop'           => ['bi-easel', 'Upcoming workshops by the ZCCs'],
        '/bulletin'           => ['bi-newspaper', 'News, notices and updates'],
        '/faq'                => ['bi-question-circle', 'Answers to common questions'],
        '/gallery'            => ['bi-images', 'Photos and videos from performances'],
        '/events'             => ['bi-calendar-event', 'Cultural events across India'],
    ];

    public function up(): void
    {
        Schema::table('menu_items', function (Blueprint $t) {
            $t->string('description', 120)->nullable()->after('url');
            $t->string('icon', 40)->nullable()->after('description');
        });

        foreach (self::CURRENT as $url => [$icon, $description]) {
            DB::table('menu_items')->where('url', $url)->whereNotNull('parent_id')->where('parent_id', '>', 0)
                ->update(['icon' => $icon, 'description' => $description]);
        }
    }

    public function down(): void
    {
        Schema::table('menu_items', function (Blueprint $t) {
            $t->dropColumn(['description', 'icon']);
        });
    }
};
