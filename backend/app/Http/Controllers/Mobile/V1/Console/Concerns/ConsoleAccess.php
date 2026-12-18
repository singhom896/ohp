<?php

namespace App\Http\Controllers\Mobile\V1\Console\Concerns;

use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Support\Facades\Auth;

/**
 * Data scope of the console roles, same rules as the web:
 *  - ZCC officials (role 8): artists of their member States / UTs (ZccScope);
 *    country-scoped masters / events use their own country.
 *  - Department (role 4): artists of their own country.
 *  - Super Admin / Admin / Ministry: everything.
 */
trait ConsoleAccess
{
    protected function isZcc(): bool
    {
        return ZccScope::isZcc();
    }

    protected function viewer(): User
    {
        return Auth::user();
    }

    /** Country of a country-scoped role (4, 8); null for national roles. */
    protected function scopedCountry(): ?int
    {
        $user = $this->viewer();
        if (! in_array((int) $user->role_id, [4, 8, 12], true)) {
            return null;
        }
        abort_unless($user->country_id, 403, 'Your account is not linked to a country.');

        return (int) $user->country_id;
    }

    /** Limit an artist (users) query to what the viewer may see. */
    protected function scopeArtists($query, string $alias = 'users')
    {
        if ($this->isZcc()) {
            return ZccScope::apply($query, $alias);
        }
        if ((int) $this->viewer()->role_id === 4) {
            $country = $this->scopedCountry();

            return $query->where("{$alias}.country_id", $country);
        }

        return $query;
    }

    /** View access: as authorizeArtist, plus a ZCC asked to take the artist over (read-only). */
    protected function authorizeView(object $artist): void
    {
        if ($this->isZcc()) {
            ZccScope::authorizeView($artist);
        } else {
            $this->authorizeArtist($artist);
        }
    }

    protected function authorizeArtist(object $artist): void
    {
        if ($this->isZcc()) {
            ZccScope::authorize($artist);
        } elseif ((int) $this->viewer()->role_id === 4) {
            abort_if((int) ($artist->country_id ?? 0) !== $this->scopedCountry(), 403, 'You can manage registrations only for your assigned country.');
        }
    }
}
