<?php

namespace App\Support;

/**
 * Account Suspend / Revoke (users.account_status). A suspension with an end date
 * lapses by itself after that date (no scheduler needed): every check here
 * treats it as normal from the next day.
 *
 *   AccountStatus::visible($query, 'u');   // hide suspended / revoked accounts in listings
 *   AccountStatus::effective($user);       // 'active' | 'suspended' | 'revoked'
 */
class AccountStatus
{
    public const SUSPENDED = 'suspended';
    public const REVOKED = 'revoked';

    /** Accounts that can be suspended / revoked. */
    public const ARTIST_ROLES = [5, 6, 7];
    public const PARTNER_ROLE = 11;

    /** 'active' | 'suspended' | 'revoked' for a users row (model or stdClass). */
    public static function effective(object $user): string
    {
        $status = $user->account_status ?? null;
        if ($status === self::REVOKED) {
            return self::REVOKED;
        }
        if ($status === self::SUSPENDED && ! self::lapsed($user->account_status_until ?? null)) {
            return self::SUSPENDED;
        }

        return 'active';
    }

    /**
     * Routes a suspended account may still change (path patterns of Request::is()): signing out,
     * switching between its own accounts, its own password, notifications, and the DPDP data
     * rights (Privacy & Data Settings), which a suspension cannot take away.
     */
    public const SUSPENDED_ALLOWED = [
        '*auth/logout', '*auth/switch-account', '*auth/password', '*console/password',
        '*notifications', '*notifications/*', '*privacy/*',
    ];

    /** Login / session block message (revoked only; a suspended account signs in read-only), or null. */
    public static function loginBlockReason(object $user): ?string
    {
        return self::effective($user) === self::REVOKED ? self::blockReason($user) : null;
    }

    /** What a suspended account is told (banner, refused changes), or null when not suspended. */
    public static function suspendedNotice(object $user): ?string
    {
        return self::effective($user) === self::SUSPENDED
            ? self::blockReason($user).' You can sign in and view your account, but you cannot make any changes until the suspension ends.'
            : null;
    }

    /** Status message (suspended or revoked), or null. */
    public static function blockReason(object $user): ?string
    {
        $reason = trim((string) ($user->account_status_reason ?? ''));
        $contact = ' Please contact the '.(in_array((int) ($user->role_id ?? 0), self::ARTIST_ROLES, true) ? 'Zonal Cultural Centre' : 'administrator').' for help.';

        return match (self::effective($user)) {
            self::REVOKED => 'Your account has been revoked.'.($reason !== '' ? ' Reason: '.$reason.'.' : '').$contact,
            self::SUSPENDED => 'Your account has been suspended'
                .(($until = $user->account_status_until ?? null) ? ' until '.\Illuminate\Support\Carbon::parse($until)->format('d M Y') : '')
                .'.'.($reason !== '' ? ' Reason: '.$reason.'.' : '').$contact,
            default => null,
        };
    }

    /** Keep only accounts that are not suspended / revoked ($alias = users table alias). */
    public static function visible($query, string $alias = 'users')
    {
        return $query->where(fn ($w) => $w->whereNull("{$alias}.account_status")
            ->orWhere(fn ($s) => $s->where("{$alias}.account_status", self::SUSPENDED)
                ->whereNotNull("{$alias}.account_status_until")
                ->where("{$alias}.account_status_until", '<', now()->toDateString())));
    }

    /** Keep only accounts suspended right now. */
    public static function suspended($query, string $alias = 'users')
    {
        return $query->where("{$alias}.account_status", self::SUSPENDED)
            ->where(fn ($w) => $w->whereNull("{$alias}.account_status_until")->orWhere("{$alias}.account_status_until", '>=', now()->toDateString()));
    }

    /** Status block for API payloads (list rows, detail pages). */
    public static function summary(object $user): array
    {
        $status = self::effective($user);

        return [
            'status' => $status,
            'reason' => $status === 'active' ? null : ($user->account_status_reason ?? null),
            'until' => $status === self::SUSPENDED ? ($user->account_status_until ?? null) : null,
            'since' => $status === 'active' || empty($user->account_status_at) ? null : \Illuminate\Support\Carbon::parse($user->account_status_at)->toIso8601String(),
        ];
    }

    private static function lapsed(mixed $until): bool
    {
        return $until !== null && $until !== '' && \Illuminate\Support\Carbon::parse($until)->endOfDay()->isPast();
    }
}
