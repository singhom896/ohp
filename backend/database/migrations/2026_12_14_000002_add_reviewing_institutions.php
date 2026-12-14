<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * National institutions that review artist profiles like a Zonal Cultural Centre.
 * An artist may choose one of them in My Profile ("Verifying Organisation");
 * the profile then goes to that institution for approval instead of the ZCC.
 *
 * They are rows of zonal_cultural_centres with kind = 'institution' (no member
 * States), so their officials are role-8 users with users.zcc_id = the row id
 * and reuse the ZCC review screens (App\Support\ZccScope).
 */
return new class extends Migration
{
    public const INSTITUTIONS = [
        ['CCRT', 'Centre for Cultural Resources and Training', 'New Delhi'],
        ['KF', 'Kalakshetra Foundation', 'Chennai'],
        ['NSD', 'National School of Drama', 'New Delhi'],
        ['SNA', 'Sangeet Natak Akademi', 'New Delhi'],
    ];

    public function up(): void
    {
        if (! Schema::hasColumn('zonal_cultural_centres', 'kind')) {
            Schema::table('zonal_cultural_centres', function (Blueprint $t) {
                // 'zcc' = Zonal Cultural Centre (member States); 'institution' = chosen by the artist.
                $t->string('kind', 20)->default('zcc')->index();
            });
        }

        $now = now();
        foreach (self::INSTITUTIONS as $i => [$code, $name, $hq]) {
            if (DB::table('zonal_cultural_centres')->where('code', $code)->exists()) {
                continue;
            }
            DB::table('zonal_cultural_centres')->insert([
                'code' => $code, 'name' => $name, 'headquarters' => $hq, 'kind' => 'institution',
                'position' => 101 + $i, 'status' => 1, 'created_at' => $now, 'updated_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        $ids = DB::table('zonal_cultural_centres')->where('kind', 'institution')->pluck('id');
        DB::table('users')->whereIn('zcc_id', $ids)->update(['zcc_id' => null]);
        DB::table('users')->whereIn('preferred_zcc_id', $ids)->update(['preferred_zcc_id' => null]);
        DB::table('zonal_cultural_centres')->whereIn('id', $ids)->delete();
        if (Schema::hasColumn('zonal_cultural_centres', 'kind')) {
            Schema::table('zonal_cultural_centres', fn (Blueprint $t) => $t->dropColumn('kind'));
        }
    }
};
