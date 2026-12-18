<?php

namespace App\Services;

use App\Models\User;
use App\Models\UserConsent;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * DPDP consent logging. Every grant and withdrawal is written to
 * user_consents (append-only). A purpose is logged only when its state
 * changes from the last logged state, so saving a profile repeatedly does
 * not flood the log, while the first save after this went live records the
 * current state.
 */
class ConsentService
{
    public const SOURCE_REGISTRATION = 'registration';
    public const SOURCE_PROFILE = 'profile_update';
    public const SOURCE_PRIVACY = 'privacy_settings';
    public const SOURCE_ADMIN = 'admin';

    /**
     * Log the given purposes ([purpose_code => granted]) for $user.
     * Unchanged purposes are skipped unless $force (registration: always log).
     */
    public function record(User $user, array $purposes, string $source, ?Request $request = null, bool $force = false): void
    {
        $request ??= request();
        $latest = $force ? [] : $this->current($user->id);
        $now = now();
        $rows = [];

        foreach ($purposes as $code => $granted) {
            if ($granted === null || ! array_key_exists($code, config('dpdp.purposes'))) {
                continue;
            }
            $granted = (bool) $granted;
            if (! $force && array_key_exists($code, $latest) && $latest[$code] === $granted) {
                continue;
            }
            $rows[] = [
                'user_id' => $user->id,
                'role' => (int) $user->role_id ?: null,
                'purpose_code' => $code,
                'notice_version' => (string) config('dpdp.notice_version'),
                'is_granted' => $granted,
                'source' => $source,
                'ip_address' => $request?->ip(),
                'user_agent' => $request ? mb_substr((string) $request->userAgent(), 0, 500) : null,
                'created_at' => $now,
                'updated_at' => $now,
            ];
        }

        if ($rows) {
            UserConsent::query()->insert($rows);
        }
    }

    /**
     * Consents carried by an artist profile snapshot (My Profile form).
     * A purpose the form did not send (null) is not logged.
     */
    public static function fromProfileValues(array $values, string $type): array
    {
        $flag = fn (string $k) => array_key_exists($k, $values) && $values[$k] !== null && $values[$k] !== '' ? (bool) $values[$k] : null;

        return array_filter([
            'accuracy' => $flag('declaration'),
            'privacy_notice' => $flag('privacy') ?: null, // ticking is consent; an unticked box is not a withdrawal
            'authorisation' => $type === 'organisation' ? $flag('authorisation') : null,
            'public_directory' => $flag('public_profile') ?? false,
        ], fn ($v) => $v !== null);
    }

    /** Latest logged state per purpose: [purpose_code => bool]. */
    public function current(int $userId): array
    {
        return DB::table('user_consents')
            ->where('user_id', $userId)
            ->whereIn('id', DB::table('user_consents')->where('user_id', $userId)->groupBy('purpose_code')->selectRaw('MAX(id)'))
            ->pluck('is_granted', 'purpose_code')
            ->map(fn ($v) => (bool) $v)
            ->all();
    }

    /** Consent history for the Privacy & Data Settings page (newest first). */
    public function history(int $userId, int $limit = 50): array
    {
        $labels = config('dpdp.purposes');

        return DB::table('user_consents')->where('user_id', $userId)->orderByDesc('id')->limit($limit)
            ->get(['purpose_code', 'is_granted', 'notice_version', 'source', 'created_at'])
            ->map(fn ($r) => [
                'purpose' => $r->purpose_code,
                'label' => $labels[$r->purpose_code] ?? $r->purpose_code,
                'granted' => (bool) $r->is_granted,
                'notice_version' => $r->notice_version,
                'source' => $r->source,
                'at' => $r->created_at,
            ])->all();
    }
}
