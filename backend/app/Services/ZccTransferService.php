<?php

namespace App\Services;

use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Transfer of Profile: the case of an Artist, Artist Group or Organisation moves from one
 * reviewing organisation to another. Any Zonal Cultural Centre, SNA, NSD, CCRT or Kalakshetra
 * Foundation can send to any other (all are rows of zonal_cultural_centres; "ZCC" below means any of them).
 *
 *  - A ZCC official that manages the artist asks another ZCC to take it over (with a reason).
 *  - The artist stays with the current ZCC while the request is pending. The receiving
 *    ZCC can open the profile read-only to decide.
 *  - Accepted: users.assigned_zcc_id = receiving ZCC; only that ZCC manages the artist now.
 *    Rejected (with remarks) or cancelled by the requesting ZCC: nothing changes.
 *  - One pending request per artist at a time.
 */
class ZccTransferService
{
    public const ARTIST_ROLES = [5, 6, 7];

    public function __construct(private readonly NotificationService $notifications) {}

    private const TYPE_LABELS = [5 => 'Individual Artist', 6 => 'Artist Group', 7 => 'Institute / Organization'];

    /**
     * Transfer of Profile list: ZCC officials see requests to (incoming) or from (outgoing)
     * the own ZCC; Admin / Ministry see all. ?direction=&status=&search=&page=
     */
    public function listing(User $viewer, \Illuminate\Http\Request $request): array
    {
        $data = $request->validate([
            'direction' => ['nullable', \Illuminate\Validation\Rule::in(['incoming', 'outgoing'])],
            'status'    => ['nullable', \Illuminate\Validation\Rule::in(['pending', 'accepted', 'rejected', 'cancelled', 'all'])],
            'search'    => ['nullable', 'string', 'max:100'],
        ]);
        $isZcc = ZccScope::isZcc($viewer);
        $own = $isZcc ? (ZccScope::zccId($viewer) ?? -1) : null;
        $direction = $data['direction'] ?? 'incoming';
        $status = $data['status'] ?? 'pending';

        $base = DB::table('zcc_transfers as t')->join('users as u', 'u.id', '=', 't.user_id')
            ->when($isZcc, fn ($q) => $q->where($direction === 'incoming' ? 't.to_zcc_id' : 't.from_zcc_id', $own))
            ->when(filled($data['search'] ?? null), function ($q) use ($data) {
                $s = '%'.mb_strtolower(trim($data['search'])).'%';
                $q->where(fn ($w) => $w->whereRaw('LOWER(u.full_name) LIKE ?', [$s])->orWhereRaw('LOWER(u.regno) LIKE ?', [$s])->orWhere('u.email', trim($data['search']))); // DPDP: exact email (users.email_hash)
            });

        $counts = (clone $base)->select('t.status', DB::raw('COUNT(*) as n'))->groupBy('t.status')->pluck('n', 't.status');
        $page = (clone $base)->when($status !== 'all', fn ($q) => $q->where('t.status', $status))
            ->orderByRaw("CASE WHEN t.status = 'pending' THEN 0 ELSE 1 END")->orderByDesc('t.id')
            ->select('t.*', 'u.full_name as artist_name', 'u.regno', 'u.email', 'u.role_id', 'u.state as artist_state', 'u.verified_status')
            ->paginate(15);

        $states = DB::table('states')->whereIn('id', collect($page->items())->pluck('artist_state')->filter()->unique())->pluck('StateName', 'id');

        return [
            'items' => collect($page->items())->map(fn ($t) => $this->present($t, $viewer) + [
                'artist_name'     => $t->artist_name,
                'regno'           => $t->regno,
                'email'           => $t->email,
                'type_label'      => self::TYPE_LABELS[(int) $t->role_id] ?? '—',
                'state_name'      => $states[$t->artist_state] ?? null,
                'verified_status' => $t->verified_status === null ? null : (int) $t->verified_status,
            ])->values(),
            'counts' => ['pending' => (int) ($counts['pending'] ?? 0), 'accepted' => (int) ($counts['accepted'] ?? 0),
                'rejected' => (int) ($counts['rejected'] ?? 0), 'cancelled' => (int) ($counts['cancelled'] ?? 0)],
            'is_zcc' => $isZcc,
            'meta'   => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total(),
                'from' => $page->firstItem(), 'to' => $page->lastItem()],
        ];
    }

    /** The ZCC official asks another ZCC to take the artist over. */
    public function request(User $viewer, int $artistId, int $toZccId, string $reason): object
    {
        $fromZccId = $this->ownZcc($viewer);
        $artist = User::query()->whereIn('role_id', self::ARTIST_ROLES)->findOrFail($artistId);
        ZccScope::authorize($artist, $viewer);

        if ((int) $artist->verified_status === 1) {
            throw ValidationException::withMessages(['to_zcc_id' => 'A verified artist cannot be transferred.']);
        }
        if ($toZccId === $fromZccId) {
            throw ValidationException::withMessages(['to_zcc_id' => 'Choose an organisation other than your own.']);
        }
        if (! DB::table('zonal_cultural_centres')->where('id', $toZccId)->where('status', 1)->exists()) {
            throw ValidationException::withMessages(['to_zcc_id' => 'Choose an active Zonal Cultural Centre or institution.']);
        }

        $transfer = DB::transaction(function () use ($artist, $fromZccId, $toZccId, $reason, $viewer) {
            // One pending request per artist (lock the artist row against a parallel request).
            DB::table('users')->where('id', $artist->id)->lockForUpdate()->first();
            if (DB::table('zcc_transfers')->where('user_id', $artist->id)->where('status', 'pending')->exists()) {
                throw ValidationException::withMessages(['to_zcc_id' => 'A transfer request for this artist is already pending.']);
            }
            $id = DB::table('zcc_transfers')->insertGetId([
                'user_id' => $artist->id, 'from_zcc_id' => $fromZccId, 'to_zcc_id' => $toZccId,
                'status' => 'pending', 'reason' => $reason, 'requested_by' => $viewer->id,
                'created_at' => now(), 'updated_at' => now(),
            ]);

            return DB::table('zcc_transfers')->find($id);
        });

        $this->notifications->notify(
            $this->officials($toZccId),
            'Artist transfer request',
            sprintf('%s asks your organisation to take over %s (%s). Accept or reject it in Transfer of Profile.', $this->zccName($fromZccId), $artist->full_name, $artist->regno ?? 'no reg. no.'),
            '/zcc-transfers',
        );

        return $transfer;
    }

    /** The receiving ZCC accepts: the artist moves to it. */
    public function accept(User $viewer, int $transferId, ?string $remarks): void
    {
        $t = $this->decide($viewer, $transferId, 'accepted', $remarks, function ($t) {
            if ((int) DB::table('users')->where('id', $t->user_id)->value('verified_status') === 1) {
                throw ValidationException::withMessages(['status' => 'The artist has been verified in the meantime and can no longer be transferred. Reject the request instead.']);
            }
            DB::table('users')->where('id', $t->user_id)->update(['assigned_zcc_id' => $t->to_zcc_id, 'updated_at' => now()]);
        });
        $to = $this->zccName($t->to_zcc_id);
        $artist = DB::table('users')->where('id', $t->user_id)->first(['full_name', 'regno']);

        $this->notifications->notify(
            $this->requesterAndSenders($t),
            'Artist transfer accepted',
            sprintf('%s accepted the transfer of %s (%s). The artist is now managed by %s.', $to, $artist->full_name, $artist->regno ?? 'no reg. no.', $to),
            '/zcc-transfers',
        );
        $this->notifications->notify(
            (int) $t->user_id,
            'Your profile has been transferred',
            sprintf('Your artist profile is now managed by %s.', $to),
            '/application',
        );
    }

    /** The receiving ZCC rejects: the artist stays with the current ZCC. */
    public function reject(User $viewer, int $transferId, string $remarks): void
    {
        $t = $this->decide($viewer, $transferId, 'rejected', $remarks);
        $artist = DB::table('users')->where('id', $t->user_id)->first(['full_name', 'regno']);

        $this->notifications->notify(
            $this->requesterAndSenders($t),
            'Artist transfer rejected',
            sprintf('%s did not accept the transfer of %s (%s): %s', $this->zccName($t->to_zcc_id), $artist->full_name, $artist->regno ?? 'no reg. no.', $remarks),
            '/zcc-transfers',
        );
    }

    /** The requesting ZCC withdraws its pending request. */
    public function cancel(User $viewer, int $transferId): void
    {
        $zcc = $this->ownZcc($viewer);
        $t = DB::transaction(function () use ($transferId, $zcc, $viewer) {
            $t = DB::table('zcc_transfers')->where('id', $transferId)->lockForUpdate()->first();
            abort_unless($t && (int) $t->from_zcc_id === $zcc, 404, 'Transfer request not found.');
            $this->assertPending($t);
            DB::table('zcc_transfers')->where('id', $t->id)->update([
                'status' => 'cancelled', 'decided_by' => $viewer->id, 'decided_at' => now(), 'updated_at' => now(),
            ]);

            return $t;
        });
        $artist = DB::table('users')->where('id', $t->user_id)->first(['full_name', 'regno']);

        $this->notifications->notify(
            $this->officials((int) $t->to_zcc_id),
            'Artist transfer request withdrawn',
            sprintf('%s withdrew its request to transfer %s (%s).', $this->zccName($t->from_zcc_id), $artist->full_name, $artist->regno ?? 'no reg. no.'),
            '/zcc-transfers',
        );
    }

    /** Pending request of an artist, with what the viewer may do with it (artist preview). */
    public function pendingFor(int $artistId, User $viewer): ?array
    {
        $t = DB::table('zcc_transfers')->where('user_id', $artistId)->where('status', 'pending')->latest('id')->first();

        return $t ? $this->present($t, $viewer) : null;
    }

    /** Past requests of an artist, newest first (artist preview). */
    public function historyFor(int $artistId, User $viewer): array
    {
        return DB::table('zcc_transfers')->where('user_id', $artistId)->where('status', '!=', 'pending')->latest('id')->limit(10)->get()
            ->map(fn ($t) => $this->present($t, $viewer))->all();
    }

    /** Active ZCCs and institutions the viewer may transfer this artist to (empty when it may not request one). */
    public function targetsFor(object $artist, User $viewer): array
    {
        $own = ZccScope::isZcc($viewer) ? ZccScope::zccId($viewer) : null;
        // An approved artist stays with the ZCC that approved it.
        if (! $own || (int) $artist->verified_status === 1 || ! ZccScope::canAccess($artist, $viewer)) {
            return [];
        }

        return DB::table('zonal_cultural_centres')->where('status', 1)->where('id', '!=', $own)->orderBy('position')
            ->get(['id', 'code', 'name', 'kind'])->map(fn ($z) => ['id' => (int) $z->id, 'code' => $z->code, 'name' => $z->name, 'kind' => $z->kind])->all();
    }

    /** One transfer, as the screens show it. */
    public function present(object $t, User $viewer): array
    {
        $own = ZccScope::isZcc($viewer) ? ZccScope::zccId($viewer) : null;
        $names = fn ($id) => $id ? DB::table('users')->where('id', $id)->value('full_name') : null;
        $pending = $t->status === 'pending';

        return [
            'id'               => (int) $t->id,
            'artist_id'        => (int) $t->user_id,
            'status'           => $t->status,
            'from_zcc'         => $this->zccName($t->from_zcc_id),
            'to_zcc'           => $this->zccName($t->to_zcc_id),
            'reason'           => $t->reason,
            'requested_by'     => $names($t->requested_by),
            'requested_at'     => $t->created_at ? \Illuminate\Support\Carbon::parse($t->created_at)->toIso8601String() : null,
            'decided_by'       => $names($t->decided_by),
            'decided_at'       => $t->decided_at ? \Illuminate\Support\Carbon::parse($t->decided_at)->toIso8601String() : null,
            'decision_remarks' => $t->decision_remarks,
            'direction'        => $own === null ? null : ((int) $t->to_zcc_id === $own ? 'incoming' : ((int) $t->from_zcc_id === $own ? 'outgoing' : null)),
            'can_decide'       => $pending && $own !== null && (int) $t->to_zcc_id === $own,
            'can_cancel'       => $pending && $own !== null && (int) $t->from_zcc_id === $own,
        ];
    }

    private function decide(User $viewer, int $transferId, string $status, ?string $remarks, ?callable $apply = null): object
    {
        $zcc = $this->ownZcc($viewer);

        return DB::transaction(function () use ($transferId, $zcc, $viewer, $status, $remarks, $apply) {
            $t = DB::table('zcc_transfers')->where('id', $transferId)->lockForUpdate()->first();
            abort_unless($t && (int) $t->to_zcc_id === $zcc, 404, 'Transfer request not found.');
            $this->assertPending($t);
            DB::table('zcc_transfers')->where('id', $t->id)->update([
                'status' => $status, 'decided_by' => $viewer->id, 'decided_at' => now(),
                'decision_remarks' => $remarks ?: null, 'updated_at' => now(),
            ]);
            if ($apply) {
                $apply($t);
            }

            return $t;
        });
    }

    private function assertPending(object $t): void
    {
        if ($t->status !== 'pending') {
            throw ValidationException::withMessages(['status' => 'This transfer request was already '.$t->status.'.']);
        }
    }

    private function ownZcc(User $viewer): int
    {
        $id = ZccScope::isZcc($viewer) ? ZccScope::zccId($viewer) : null;
        abort_unless($id, 403, 'Only officials of a Zonal Cultural Centre or a reviewing institution can transfer artists.');

        return $id;
    }

    private function zccName(mixed $id): ?string
    {
        return $id ? DB::table('zonal_cultural_centres')->where('id', $id)->value('name') : null;
    }

    /** @return int[] active officials of a ZCC */
    private function officials(int $zccId): array
    {
        return DB::table('users')->whereIn('role_id', ZccScope::ROLES)->where('active', 1)->where('zcc_id', $zccId)->pluck('id')->map(fn ($v) => (int) $v)->all();
    }

    /** @return int[] the official who asked, and the other officials of the sending ZCC */
    private function requesterAndSenders(object $t): array
    {
        return array_values(array_unique(array_merge([(int) $t->requested_by], $t->from_zcc_id ? $this->officials((int) $t->from_zcc_id) : [])));
    }
}
