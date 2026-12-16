<?php

namespace App\Services;

use App\Mail\ArtistPerformanceCallMail;
use App\Models\User;
use App\Support\MailDate;
use App\Support\ZccScope;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Performance calls: the ZCC (or Admin) invites an artist, group or organisation
 * to perform, physically or online, while the registration is being reviewed.
 * Optional: a registration can also be decided without one.
 *
 * An artist has at most one open (scheduled) call; scheduling again reschedules it.
 */
class ArtistPerformanceService
{
    private const TABLE = 'artist_performance_calls';

    public function __construct(
        private readonly NotificationService $notifications,
        private readonly EmailService $emails,
    ) {}

    /** Every call of an artist, newest first. Reviewer notes are for reviewers only. */
    public function history(int $userId): array
    {
        return DB::table(self::TABLE)->where('user_id', $userId)->orderByDesc('id')->get()
            ->map(fn ($c) => $this->present($c) + ['remarks' => $c->remarks])->all();
    }

    /** The open call shown to the artist. */
    public function open(int $userId): ?array
    {
        $call = DB::table(self::TABLE)->where('user_id', $userId)->where('status', 'scheduled')->latest('id')->first();

        return $call ? $this->present($call) : null;
    }

    /** @return array{rescheduled: bool, emailed: bool} */
    public function schedule(int $userId, array $data): array
    {
        $at = Carbon::parse($data['date'].' '.$data['time']);
        if ($at->lte(now())) {
            throw ValidationException::withMessages(['time' => 'Choose a date and time in the future.']);
        }

        $centre = null;
        if ($data['mode'] === 'physical') {
            $centre = self::centreQuery()->where('c.id', (int) $data['art_centre_id'])->first();
            if (! $centre) {
                throw ValidationException::withMessages(['art_centre_id' => 'Choose an active Performance Centre of your ZCC.']);
            }
        }

        [$user, $call, $rescheduled] = DB::transaction(function () use ($userId, $data, $at, $centre) {
            $user = $this->lockArtist($userId, [0]);
            $row = [
                'mode' => $data['mode'],
                'scheduled_at' => $at,
                'art_centre_id' => $centre ? (int) $centre->id : null,
                'venue' => $centre ? self::centreVenue($centre) : null,
                'meeting_link' => $data['mode'] === 'online' ? trim($data['meeting_link']) : null,
                'instructions' => trim((string) ($data['instructions'] ?? '')) ?: null,
                'updated_by' => Auth::id(),
                'updated_at' => now(),
            ];
            $open = DB::table(self::TABLE)->where('user_id', $userId)->where('status', 'scheduled')->first();
            if ($open) {
                DB::table(self::TABLE)->where('id', $open->id)->update($row);
            }
            $id = $open->id ?? DB::table(self::TABLE)->insertGetId($row + [
                'user_id' => $userId, 'status' => 'scheduled', 'created_by' => Auth::id(), 'created_at' => now(),
            ]);

            return [$user, DB::table(self::TABLE)->find($id), (bool) $open];
        });

        $emailed = $this->inform($user, $call, $rescheduled ? 'rescheduled' : 'scheduled');

        return ['rescheduled' => $rescheduled, 'emailed' => $emailed];
    }

    /** Mark the open call completed (with notes) or cancel it (the artist is informed). */
    public function close(int $userId, int $callId, string $status, ?string $remarks): bool
    {
        [$user, $call] = DB::transaction(function () use ($userId, $callId, $status, $remarks) {
            // Also possible while the artist is correcting the profile (3).
            $user = $this->lockArtist($userId, [0, 3]);
            $call = DB::table(self::TABLE)->where('id', $callId)->where('user_id', $userId)->first();
            abort_if(! $call, 404);
            if ($call->status !== 'scheduled') {
                throw ValidationException::withMessages(['status' => 'This performance is already completed or cancelled.']);
            }
            if ($status === 'completed' && Carbon::parse($call->scheduled_at)->isFuture()) {
                throw ValidationException::withMessages(['status' => 'The performance can be marked completed only after its scheduled time.']);
            }
            DB::table(self::TABLE)->where('id', $callId)->update([
                'status' => $status, 'remarks' => $remarks, 'updated_by' => Auth::id(), 'updated_at' => now(),
            ]);

            return [$user, DB::table(self::TABLE)->find($callId)];
        });

        return $status === 'cancelled' ? $this->inform($user, $call, 'cancelled') : true;
    }

    /** Has the artist completed a performance? Required before a ZCC approves / rejects the registration. */
    public static function hasCompleted(int $userId): bool
    {
        return DB::table(self::TABLE)->where('user_id', $userId)->where('status', 'completed')->exists();
    }

    /**
     * A ZCC must see the artist perform (online / offline) before approving (1) or
     * rejecting (2) the registration. Shared by the web console and the mobile API.
     */
    public static function assertCanDecide(int $userId, int $newStatus): void
    {
        if (in_array($newStatus, [1, 2], true) && ZccScope::isZcc() && ! self::hasCompleted($userId)) {
            throw ValidationException::withMessages([
                'status' => 'Call the applicant for a performance (online or offline) and mark it completed before '.($newStatus === 1 ? 'verifying' : 'rejecting').' the registration.',
            ]);
        }
    }

    /** The registration was approved / rejected: no performance is needed any more. Called inside that transaction. */
    public static function closeOnDecision(int $userId): void
    {
        DB::table(self::TABLE)->where('user_id', $userId)->where('status', 'scheduled')->update([
            'status' => 'cancelled', 'remarks' => 'Closed: the registration was decided.',
            'updated_by' => Auth::id(), 'updated_at' => now(),
        ]);
    }

    /** Active Performance Centres for a physical performance (ZCC: in its member States / UTs). */
    public static function centres(): array
    {
        return self::centreQuery()->orderBy('c.name')->get()
            ->map(fn ($c) => ['id' => (int) $c->id, 'name' => $c->name, 'venue' => self::centreVenue($c)])->all();
    }

    private static function centreQuery()
    {
        return DB::table('art_centres as c')
            ->leftJoin('states as s', 's.id', '=', 'c.state_id')
            ->leftJoin('districts as d', 'd.id', '=', 'c.district_id')
            ->where('c.status', 1)
            ->when(ZccScope::isZcc(), fn ($q) => $q->whereIn('c.state_id', ZccScope::coverage(ZccScope::zccId())['states'] ?: [-1]))
            ->select(['c.id', 'c.name', 'c.address', 'c.city', 'c.pincode', 's.StateName as state_name', 'd.DistrictName as district_name']);
    }

    /** Name and address of the centre, stored as the call's venue (shown to the artist and in emails). */
    private static function centreVenue(object $c): string
    {
        $place = implode(', ', array_unique(array_filter([$c->address, $c->city, $c->district_name, $c->state_name]))).($c->pincode ? ' - '.$c->pincode : '');

        return mb_substr(trim($c->name."\n".$place), 0, 500);
    }

    private function lockArtist(int $userId, array $statuses): User
    {
        $user = User::query()->whereIn('role_id', [5, 6, 7])->whereKey($userId)->lockForUpdate()->firstOrFail();
        if (ZccScope::isZcc()) {
            ZccScope::authorize($user);
        } elseif (hasCountryAccess()) {
            abort_if((int) $user->country_id !== (int) authUserData('country_id'), 403,
                'You can manage registrations only for your assigned country.');
        }
        if (! in_array((int) $user->verified_status, $statuses, true)) {
            throw ValidationException::withMessages(['status' => 'This registration is not waiting for review.']);
        }

        return $user;
    }

    private function inform(User $user, object $call, string $event): bool
    {
        $mode = $call->mode === 'online' ? 'online' : 'physical';
        $when = MailDate::format($call->scheduled_at);
        $title = match ($event) {
            'rescheduled' => 'Your performance has been rescheduled',
            'cancelled' => 'Your performance has been cancelled',
            default => 'You are invited for a performance',
        };
        $body = $event === 'cancelled'
            ? "The $mode performance on $when was cancelled.".($call->remarks ? ' Reason: '.$call->remarks : '')
            : ucfirst($mode)." performance on $when. ".($call->mode === 'online' ? 'Link: '.$call->meeting_link : 'Venue: '.$call->venue);
        $this->notifications->notify($user->id, $title, $body, '/application');

        return $user->email && $this->emails->send($user->email, ArtistPerformanceCallMail::class, [
            'artistName' => (string) $user->full_name,
            'registrationId' => $user->regno,
            'event' => $event,
            'mode' => $call->mode,
            'scheduledAt' => $when,
            'venue' => $call->venue,
            'meetingLink' => $call->meeting_link,
            'instructions' => $call->instructions,
            'reason' => $call->remarks,
            'loginUrl' => rtrim((string) config('app.frontend_url'), '/').'/login',
        ], (bool) config('mail_notifications.artist_performance', true));
    }

    private function present(object $c): array
    {
        $at = Carbon::parse($c->scheduled_at);

        return [
            'id' => (int) $c->id,
            'mode' => $c->mode,
            'date' => $at->toDateString(),
            'time' => $at->format('H:i'),
            'when' => $at->format('d-m-Y, h:i A'),
            'is_past' => $at->isPast(),
            'art_centre_id' => isset($c->art_centre_id) ? (int) $c->art_centre_id : null,
            'venue' => $c->venue,
            'meeting_link' => $c->meeting_link,
            'instructions' => $c->instructions,
            'status' => $c->status,
        ];
    }
}
