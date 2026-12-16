<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * State / UT and District given at registration. They decide the reviewing ZCC and
 * which opportunities match, so the account holder (Artist, Artist Group, Organisation,
 * Engagement Partner) cannot change them on the profile page.
 *
 * Older / imported accounts may have none on record: those stay editable until saved once.
 */
final class RegisteredLocation
{
    /** @return array{state_id?: string, district_id?: string} the values that are locked */
    public static function locked(User $user): array
    {
        $state = (int) $user->state;
        $district = (int) $user->district;
        if (! $state || ! DB::table('states')->where('id', $state)->exists()) {
            return [];
        }
        // A district of another State is bad data: leave it open so it can be corrected.
        $valid = $district && DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
            ->where('d.id', $district)->where('s.id', $state)->exists();

        return ['state_id' => (string) $state] + ($valid ? ['district_id' => (string) $district] : []);
    }
}
