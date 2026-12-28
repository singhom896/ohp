<?php

namespace App\Services;

use App\Mail\AccountStatusMail;
use App\Models\User;
use App\Support\AccountStatus;
use App\Support\ZccScope;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Suspend / Reinstate / Revoke / Restore an account.
 *
 * Who may act:
 *  - Super Admin (1): Artists, Artist Groups, Artist Institutions (5, 6, 7) and Engagement Partners (11);
 *  - ZCC official (8): Artists, Artist Groups, Artist Institutions of their own States / UTs,
 *    and Engagement Partners whose organisation State (profile state_id) is one of them;
 *  - Cultural Centre (role 8 linked to an "institution" centre: CCRT, Kalakshetra, NSD, SNA):
 *    the Artists, Artist Groups, Artist Institutions who chose it (from anywhere in India),
 *    and every Engagement Partner (All India).
 * Restoring a revoked account is for the Super Admin only.
 *
 * Effects: suspended = signs in read-only (JwtAuthenticate refuses changes, see
 * AccountStatus::SUSPENDED_ALLOWED); revoked = sign-in refused and open sessions ended
 * (User::accountBlockReason, checked on every API request). Both leave the public directory,
 * partner search and opportunity matching. Registration data, bookings and history are kept.
 */
class AccountStatusService
{
    public const SUPER_ADMIN = 1;
    public const ZCC = 8;

    public const ACTIONS = ['suspend', 'reinstate', 'revoke', 'restore'];

    public function __construct(private readonly NotificationService $notifications, private readonly EmailService $email) {}

    /** Actions $actor may take on $target now (empty = none / not allowed). */
    public function allowedActions(User $actor, object $target): array
    {
        if (! $this->mayManage($actor, $target)) {
            return [];
        }

        // Revoking is no longer offered (suspend / lift only); accounts revoked earlier can still be restored.
        return match (AccountStatus::effective($target)) {
            AccountStatus::SUSPENDED => ['reinstate'],
            AccountStatus::REVOKED => (int) $actor->role_id === self::SUPER_ADMIN ? ['restore'] : [],
            default => ['suspend'],
        };
    }

    /** May $actor see / change the account status of $target at all? */
    public function mayManage(User $actor, object $target): bool
    {
        $role = (int) $target->role_id;
        if ((int) $actor->id === (int) $target->id) {
            return false;
        }

        // Cultural Centre (12) works as a ZCC account; isCulturalCentre() tells them apart.
        $actorRole = in_array((int) $actor->role_id, ZccScope::ROLES, true) ? self::ZCC : (int) $actor->role_id;

        return match ($actorRole) {
            self::SUPER_ADMIN => in_array($role, AccountStatus::ARTIST_ROLES, true) || $role === AccountStatus::PARTNER_ROLE,
            // Artists: the ones this ZCC / Cultural Centre manages (ZccScope: own States, or for a
            // Cultural Centre the artists who chose it). Partners: own States; Cultural Centre All India.
            self::ZCC => (in_array($role, AccountStatus::ARTIST_ROLES, true) && ZccScope::canAccess($target, $actor))
                || ($role === AccountStatus::PARTNER_ROLE && ($this->isCulturalCentre($actor) || $this->partnerInZone($actor, $target))),
            default => false,
        };
    }

    /** Role 8 account of a Cultural Centre (zonal_cultural_centres.kind = institution): All India. */
    private function isCulturalCentre(User $actor): bool
    {
        $zccId = ZccScope::zccId($actor);

        return $zccId !== null && ZccScope::isInstitution($zccId);
    }

    /** Engagement Partner located (organisation State) in the ZCC official's States / UTs. */
    private function partnerInZone(User $actor, object $partner): bool
    {
        $zccId = ZccScope::zccId($actor);
        if (! $zccId || ZccScope::isInstitution($zccId)) {
            return false; // Cultural Centres are All India (isCulturalCentre)
        }
        $stateId = DB::table('engagement_partner_profiles')->where('user_id', $partner->id)->value('state_id') ?? ($partner->state ?? null);

        return $stateId !== null && in_array((int) $stateId, ZccScope::coverage($zccId)['states'], true);
    }

    /** @param array{action:string, reason?:?string, until?:?string} $data */
    public function apply(User $actor, int $targetId, array $data): User
    {
        $action = $data['action'];
        $reason = trim((string) ($data['reason'] ?? '')) ?: null;
        $until = $action === 'suspend' && ! empty($data['until']) ? Carbon::parse($data['until'])->toDateString() : null;

        $target = DB::transaction(function () use ($actor, $targetId, $action, $reason, $until) {
            $target = User::query()->whereKey($targetId)->lockForUpdate()->firstOrFail();
            abort_unless($this->mayManage($actor, $target), 403, 'You cannot change the status of this account.');

            if (! in_array($action, $this->allowedActions($actor, $target), true)) {
                $now = AccountStatus::effective($target);
                throw ValidationException::withMessages(['action' => $action === 'restore' && $now === AccountStatus::REVOKED
                    ? 'Only the Super Admin can restore a revoked account.'
                    : "This account is {$now}: it cannot be {$this->past($action)}."]);
            }

            $old = AccountStatus::effective($target);
            $new = match ($action) {
                'suspend' => AccountStatus::SUSPENDED,
                'revoke' => AccountStatus::REVOKED,
                default => null,
            };

            DB::table('users')->where('id', $target->id)->update([
                'account_status' => $new,
                'account_status_reason' => $new ? $reason : null,
                'account_status_until' => $new === AccountStatus::SUSPENDED ? $until : null,
                'account_status_at' => $new ? now() : null,
                'account_status_by' => $new ? $actor->id : null,
                'updated_by' => $actor->id,
                'updated_at' => now(),
            ]);

            DB::table('account_status_histories')->insert([
                'user_id' => $target->id, 'action' => $this->past($action), 'old_status' => $old, 'new_status' => $new ?? 'active',
                'reason' => $reason, 'until' => $until, 'actor_id' => $actor->id, 'actor_role' => (int) $actor->role_id, 'created_at' => now(),
            ]);

            return $target->refresh();
        });

        $this->inform($target, $action, $reason, $until);
        ActivityLog::record($this->past($action), ucfirst($this->past($action)).' the account #'.$target->id.($until ? ' until '.$until : ''),
            'account-status', (int) $target->id, array_filter(['reason' => $reason, 'until' => $until, 'role' => (int) $target->role_id]), null, (int) $actor->id, (int) $actor->role_id);

        return $target;
    }

    /** History, newest first, with the actor's name and role. */
    public function history(int $userId): array
    {
        return DB::table('account_status_histories as h')
            ->leftJoin('users as a', 'a.id', '=', 'h.actor_id')
            ->leftJoin('roles as r', 'r.role_id', '=', 'h.actor_role')
            ->where('h.user_id', $userId)->orderByDesc('h.id')->limit(50)
            ->get(['h.id', 'h.action', 'h.old_status', 'h.new_status', 'h.reason', 'h.until', 'h.created_at', 'a.full_name as actor', 'r.name as actor_role'])
            ->map(fn ($h) => [
                'id' => $h->id, 'action' => $h->action, 'old_status' => $h->old_status, 'new_status' => $h->new_status,
                'reason' => $h->reason, 'until' => $h->until, 'at' => Carbon::parse($h->created_at)->toIso8601String(),
                'by' => $h->actor, 'by_role' => $h->actor_role,
            ])->all();
    }

    private function past(string $action): string
    {
        return ['suspend' => 'suspended', 'reinstate' => 'reinstated', 'revoke' => 'revoked', 'restore' => 'restored'][$action] ?? $action;
    }

    /** In-app notification (seen after reinstatement) and an email (they may not be able to sign in). */
    private function inform(User $user, string $action, ?string $reason, ?string $until): void
    {
        $untilText = $until ? ' until '.Carbon::parse($until)->format('d M Y') : '';
        [$title, $body] = match ($action) {
            'suspend' => ['Your account has been suspended', 'Your account has been suspended'.$untilText.'.'.($reason ? ' Reason: '.$reason : '')],
            'revoke' => ['Your account has been revoked', 'Your account has been revoked.'.($reason ? ' Reason: '.$reason : '')],
            'reinstate' => ['Your account has been reinstated', 'Your suspension has been lifted. You can use your account again.'.($reason ? ' Note: '.$reason : '')],
            default => ['Your account has been restored', 'Your account has been restored. You can use your account again.'.($reason ? ' Note: '.$reason : '')],
        };
        $this->notifications->notify((int) $user->id, $title, $body, '/dashboard');

        if ($user->email) {
            $this->email->send((string) $user->email, AccountStatusMail::class, [
                (string) ($user->full_name ?: 'User'), $user->regno, $this->past($action), $reason, $until,
                rtrim((string) config('app.frontend_url', config('app.url')), '/').'/login',
            ], (bool) config('mail_notifications.account_status', true));
        }
    }
}
