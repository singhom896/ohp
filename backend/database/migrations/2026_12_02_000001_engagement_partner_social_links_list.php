<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Engagement Partners: social media links become a list the partner builds one
 * by one ("Add Social Media" -> platform -> handle / link) instead of four fixed
 * fields. The old facebook / instagram / twitter / youtube values are copied
 * into social_links ([{platform, value}, ...]) and the columns dropped.
 */
return new class extends Migration
{
    private const TABLE = 'engagement_partner_profiles';
    private const OLD = ['facebook', 'instagram', 'twitter', 'youtube'];

    public function up(): void
    {
        if (! Schema::hasColumn(self::TABLE, 'social_links')) {
            Schema::table(self::TABLE, fn (Blueprint $t) => $t->json('social_links')->nullable()->after('website'));
        }

        $old = array_values(array_filter(self::OLD, fn ($c) => Schema::hasColumn(self::TABLE, $c)));
        if ($old === []) {
            return;
        }

        DB::table(self::TABLE)->select(['id', ...$old])->orderBy('id')->chunkById(200, function ($rows) use ($old) {
            foreach ($rows as $row) {
                $links = [];
                foreach ($old as $c) {
                    if (filled($row->{$c})) {
                        $links[] = ['platform' => $c, 'value' => trim($row->{$c})];
                    }
                }
                if ($links) {
                    DB::table(self::TABLE)->where('id', $row->id)->update(['social_links' => json_encode($links)]);
                }
            }
        });

        Schema::table(self::TABLE, fn (Blueprint $t) => $t->dropColumn($old));
    }

    public function down(): void
    {
        Schema::table(self::TABLE, function (Blueprint $t) {
            foreach (array_reverse(self::OLD) as $c) {
                if (! Schema::hasColumn(self::TABLE, $c)) {
                    $t->string($c, 255)->nullable()->after('website');
                }
            }
        });

        if (! Schema::hasColumn(self::TABLE, 'social_links')) {
            return;
        }

        // First link of each of the four platforms goes back to its column; others are lost.
        DB::table(self::TABLE)->whereNotNull('social_links')->orderBy('id')->chunkById(200, function ($rows) {
            foreach ($rows as $row) {
                $values = [];
                foreach (json_decode((string) $row->social_links, true) ?: [] as $link) {
                    $p = $link['platform'] ?? '';
                    if (in_array($p, self::OLD, true) && ! isset($values[$p])) {
                        $values[$p] = mb_substr((string) ($link['value'] ?? ''), 0, 255);
                    }
                }
                if ($values) {
                    DB::table(self::TABLE)->where('id', $row->id)->update($values);
                }
            }
        });

        Schema::table(self::TABLE, fn (Blueprint $t) => $t->dropColumn('social_links'));
    }
};
