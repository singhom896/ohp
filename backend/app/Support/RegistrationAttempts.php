<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * How often an artist may send the registration to the Zonal Cultural Centre.
 *
 *  - The artist submits the profile; the ZCC verifies it (art form, performance link).
 *  - Each rejection by the ZCC locks the artist for one year: the corrected profile
 *    can be sent again only after users.resubmit_after.
 *  - At most 3 submissions: the 3rd rejection blocks the account permanently
 *    (users.registration_blocked_at); the artist can no longer sign in.
 *
 * "Request Changes" (verified_status 3) is not a rejection and does not count.
 */
final class RegistrationAttempts
{
    public const MAX = 3;

    public const LOCK_MONTHS = 12;

    /** Record a ZCC rejection of the registration. Call inside the decision's transaction. */
    public static function recordRejection(int $userId): void
    {
        $count = (int) DB::table('users')->where('id', $userId)->value('registration_rejections') + 1;
        DB::table('users')->where('id', $userId)->update([
            'registration_rejections' => $count,
            'resubmit_after'          => now()->addMonthsNoOverflow(self::LOCK_MONTHS),
            'registration_blocked_at' => $count >= self::MAX ? now() : null,
        ]);
    }

    /** Submissions used / left, lock and block state, for the artist and the reviewer. */
    public static function state(User $user): array
    {
        $rejections = (int) ($user->registration_rejections ?? 0);
        $after = $user->resubmit_after ? Carbon::parse($user->resubmit_after) : null;
        $locked = (int) $user->verified_status === 2 && $after && $after->isFuture();
        $blocked = (bool) $user->registration_blocked_at;
        // The current submission counts once the profile was sent (not rejected yet).
        $used = min(self::MAX, $rejections + ((int) $user->verified_status === 2 ? 0 : 1));

        return [
            'max'            => self::MAX,
            'rejections'     => $rejections,
            'submission'     => $used,
            'left'           => max(0, self::MAX - $rejections - ((int) $user->verified_status === 2 ? 0 : 1)),
            'locked'         => $locked && ! $blocked,
            'resubmit_after' => $after?->toDateString(),
            'blocked'        => $blocked,
        ];
    }

    /** Stop a rejected artist from resubmitting during the lock period or after the 3rd rejection. */
    public static function assertCanResubmit(User $user): void
    {
        if ((int) $user->verified_status !== 2) {
            return;
        }
        $s = self::state($user);
        if ($s['blocked']) {
            throw ValidationException::withMessages(['action' => 'Your registration was rejected '.self::MAX.' times and is permanently blocked. It can no longer be resubmitted.']);
        }
        if ($s['locked']) {
            throw ValidationException::withMessages(['action' => 'Your registration was rejected. You can send it to your Zonal Cultural Centre again from '
                .Carbon::parse($s['resubmit_after'])->format('d-m-Y').'. You can save your changes as a draft until then.']);
        }
    }
}
