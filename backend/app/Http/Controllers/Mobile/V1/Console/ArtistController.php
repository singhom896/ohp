<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\User;
use App\Models\ZonalCulturalCentre;
use App\Services\ArtistPerformanceService;
use App\Services\ArtistProfileService;
use App\Services\ArtistRevisionService;
use App\Services\NotificationService;
use App\Services\ZccTransferService;
use App\Support\RegistrationAttempts;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Registered Artists (module /artist) for Admins and ZCC officials.
 *
 *   GET   console/artists                 list (search, type, status, state)
 *   GET   console/artists/{id}            profile, documents, status history, performances, ZCC transfer
 *   GET   console/artists/{id}/history    full timeline (registration, profile updates, decisions)
 *   PATCH console/artists/{id}/status     approved | rejected | returned (+ remarks)
 *   POST  console/artists/{id}/performance            call / reschedule (physical: art_centre_id)
 *   POST  console/artists/{id}/zcc-transfer           { to_zcc_id, reason }
 *   PATCH console/artists/{id}/performance/{callId}   completed | cancelled
 */
class ArtistController extends MobileController
{
    use ConsoleAccess;

    private const TYPES = ['individual' => 5, 'group' => 6, 'organisation' => 7];
    private const STATUS_LABELS = [0 => 'Pending', 1 => 'Verified', 2 => 'Rejected', 3 => 'Changes Requested'];

    public function __construct(
        private readonly ArtistProfileService $profiles,
        private readonly ArtistPerformanceService $performances,
        private readonly NotificationService $notifications,
        private readonly ZccTransferService $transfers,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'type' => ['nullable', Rule::in(array_keys(self::TYPES))],
            'status' => ['nullable', Rule::in(['0', '1', '2', '3'])],
            'state_id' => ['nullable', 'integer'],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);

        $base = DB::table('users as u')
            ->leftJoin('artist_registrations as ar', 'ar.user_id', '=', 'u.id')
            ->leftJoin('artist_group_details as ag', 'ag.user_id', '=', 'u.id')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'u.id')
            ->leftJoin('states as s', 's.id', '=', 'u.state')
            ->whereIn('u.role_id', self::ARTIST_ROLES)
            ->where(fn ($w) => $w->whereNotNull('ar.id')->orWhereNotNull('ag.id')->orWhereNotNull('ai.id'));
        $base = $this->scopeArtists($base, 'u')
            ->when($f['type'] ?? null, fn ($q, $t) => $q->where('u.role_id', self::TYPES[$t]))
            ->when($f['state_id'] ?? null, function ($q, $stateId) {
                $regionId = ZccScope::regionForState((int) $stateId);
                $q->where(fn ($w) => $w->where('u.state', $stateId)
                    ->when($regionId, fn ($x) => $x->orWhere(fn ($r) => $r->whereNull('u.state')->where('u.region_id', $regionId))));
            })
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w
                ->where('u.regno', 'ilike', "%{$s}%")->orWhere('u.full_name', 'ilike', "%{$s}%")
                ->orWhere('u.email', 'ilike', "%{$s}%")->orWhere('u.mobile', 'ilike', "%{$s}%")
                ->orWhere('ar.stage_name', 'ilike', "%{$s}%")
                ->orWhere('ag.group_name', 'ilike', "%{$s}%")->orWhere('ai.institution_name', 'ilike', "%{$s}%")));

        $counts = (clone $base)->select('u.verified_status', DB::raw('COUNT(*) as c'))->groupBy('u.verified_status')->pluck('c', 'verified_status');
        $page = (clone $base)->when(isset($f['status']), fn ($q) => $q->where('u.verified_status', (int) $f['status']))
            ->orderByDesc('u.created_at')->orderByDesc('u.id')
            ->paginate($this->perPage($request), [
                'u.id', 'u.regno', 'u.role_id', 'u.full_name', 'u.email', 'u.mobile', 'u.city', 'u.verified_status', 'u.created_at', 'u.account_status', 'u.account_status_until',
                'ar.stage_name', 'ag.group_name', 'ai.institution_name', 's.StateName as state_name',
                'ar.profile_photo as ar_photo', 'ag.profile_photo as ag_photo', 'ai.institution_logo as ai_logo',
                // Latest profile update waiting for review (opens it from the list, as the web).
                DB::raw("(SELECT pr.id FROM artist_profile_revisions pr WHERE pr.user_id = u.id AND pr.status = 'submitted' ORDER BY pr.revision_number DESC LIMIT 1) as pending_update_id"),
            ], 'page', (int) ($f['page'] ?? 1));

        $states = $this->isZcc()
            ? DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')->where('z.zcc_id', ZccScope::zccId())
                ->orderBy('s.StateName')->distinct()->get(['s.id', 's.StateName as name'])
            : DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']);

        return $this->ok([
            'items' => collect($page->items())->map(fn ($a) => [
                'id' => (int) $a->id,
                'regno' => $a->regno,
                'name' => $a->group_name ?: ($a->institution_name ?: ($a->stage_name ?: $a->full_name)),
                'applicant' => $a->full_name,
                'type' => self::TYPE_LABELS[(int) $a->role_id] ?? '—',
                'account_status' => \App\Support\AccountStatus::effective($a),
                'email' => \App\Support\Pii::email($a->email),
                'mobile' => \App\Support\Pii::mobile($a->mobile),
                'location' => collect([$a->city, $a->state_name])->filter()->implode(', '),
                'photo' => $this->uploadUrl($a->ar_photo ?? $a->ag_photo ?? $a->ai_logo ?? null),
                'verified_status' => (int) $a->verified_status,
                'status_label' => self::STATUS_LABELS[(int) $a->verified_status] ?? '—',
                'pending_update_id' => $a->pending_update_id ? (int) $a->pending_update_id : null,
                'registered_at' => $this->iso($a->created_at),
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => [
                'all' => (int) $counts->sum(),
                'pending' => (int) ($counts[0] ?? 0),
                'approved' => (int) ($counts[1] ?? 0),
                'rejected' => (int) ($counts[2] ?? 0),
                'changes_requested' => (int) ($counts[3] ?? 0),
            ],
            'states' => $states,
            'can_edit' => $this->can('/artist', 'edit'),
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $artist = User::query()->whereIn('role_id', self::ARTIST_ROLES)->findOrFail($id);
        $this->authorizeView($artist);
        $snap = $this->profiles->snapshotFor($artist);
        $status = (int) $artist->verified_status;
        $canEdit = $this->can('/artist', 'edit');
        $viewer = $this->viewer();
        // Opened only because of a pending transfer to the viewer's ZCC: read-only until accepted (as the web).
        $viewOnly = $this->isZcc() && ! ZccScope::canAccess($artist);
        $canDecide = $status === 0 && $canEdit && ! $viewOnly;

        $history = DB::table('artist_status_histories as h')->leftJoin('users as by', 'by.id', '=', 'h.created_by')
            ->where('h.user_id', $artist->id)->orderByDesc('h.id')->limit(50)
            ->get(['h.old_status', 'h.new_status', 'h.remarks', 'h.created_at', 'by.full_name as by_name'])
            ->map(fn ($h) => [
                'from' => self::STATUS_LABELS[(int) $h->old_status] ?? null,
                'to' => self::STATUS_LABELS[(int) $h->new_status] ?? null,
                'remarks' => $h->remarks,
                'by' => $h->by_name,
                'at' => $this->iso($h->created_at),
            ]);

        return $this->ok([
            'artist' => [
                'id' => $artist->id,
                'regno' => $artist->regno,
                'type' => self::TYPE_LABELS[(int) $artist->role_id],
                'name' => $artist->account_name ?: $artist->full_name,
                'applicant' => $artist->full_name,
                'email' => \App\Support\Pii::email($artist->email),
                'mobile' => \App\Support\Pii::mobile($artist->mobile),
                'photo' => $this->uploadUrl($snap['files']['profile_photo'] ?? $snap['files']['institution_logo'] ?? null),
                'state' => $artist->state ? DB::table('states')->where('id', $artist->state)->value('StateName') : null,
                'district' => $artist->district ? DB::table('districts')->where('id', $artist->district)->value('DistrictName') : null,
                'verified_status' => $status,
                'status_label' => self::STATUS_LABELS[$status] ?? '—',
                'active' => (int) $artist->active === 1,
                'registered_at' => $this->iso($artist->created_at),
                'completion' => $this->profiles->completion($snap),
            ],
            'rows' => collect($this->profiles->compare($snap, $snap))
                ->map(fn ($r) => ['section' => $r['section'], 'label' => $r['label'], 'value' => $r['after']])->values(),
            'documents' => $this->documents($snap),
            'history' => $history,
            'performances' => $this->performances->history((int) $artist->id),
            // Physical performances are held at an active Performance Centre (ZCC: of its member States / UTs).
            'performance_centres' => $canDecide ? ArtistPerformanceService::centres() : [],
            // A ZCC must see a completed performance before approving / rejecting.
            'performance_required' => $this->isZcc() && ! ArtistPerformanceService::hasCompleted((int) $artist->id),
            'zccs' => ZonalCulturalCentre::query()->whereIn('id', ZccScope::zccIdsFor($artist))->orderBy('position')->pluck('name'),
            'zcc_list' => ZonalCulturalCentre::query()->whereIn('id', ZccScope::zccIdsFor($artist))->orderBy('position')->get(['id', 'code', 'name', 'headquarters']),
            // Remarks sent with the latest "Request Changes".
            'changes_requested' => $status === 3
                ? DB::table('artist_status_histories')->where('user_id', $artist->id)->where('new_status', 3)->latest('id')->value('remarks') : null,
            // Submission x of 3, 6-month lock and permanent block after the 3rd rejection.
            'attempts' => RegistrationAttempts::state($artist),
            // ZCC transfer: pending request, past requests, and the ZCCs this viewer may transfer the artist to.
            'zcc_transfer' => $this->transfers->pendingFor((int) $artist->id, $viewer),
            'zcc_transfer_history' => $this->transfers->historyFor((int) $artist->id, $viewer),
            'transfer_targets' => $this->can('/zcc-transfers', 'create') ? $this->transfers->targetsFor($artist, $viewer) : [],
            'view_only' => $viewOnly,
            'can_decide' => $canDecide,
            'can_call_performance' => $canDecide,
            'can_close_performance' => in_array($status, [0, 3], true) && $canEdit && ! $viewOnly,
        ]);
    }

    /** Full timeline: registration, profile updates, review decisions (as the web History tab). */
    public function history(int $id, ArtistRevisionService $revisions): JsonResponse
    {
        $artist = User::query()->whereIn('role_id', self::ARTIST_ROLES)->findOrFail($id);
        $this->authorizeView($artist);

        return $this->ok([
            'artist' => ['id' => $artist->id, 'name' => $artist->full_name, 'regno' => $artist->regno],
        ] + $revisions->timeline($artist, (int) $this->viewer()->id));
    }

    /** Ask another ZCC / institution to take the artist over (Transfer of Profile). */
    public function requestTransfer(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'to_zcc_id' => ['required', 'integer'],
            'reason' => ['required', 'string', 'min:5', 'max:1000'],
        ], ['reason.required' => 'Enter the reason for the transfer; the receiving organisation sees it.']);
        $this->transfers->request($request->user(), $id, (int) $data['to_zcc_id'], trim($data['reason']));

        return $this->ok(null, 'Transfer request sent. The artist stays with your organisation until the receiving organisation accepts it.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::in(['approved', 'rejected', 'returned'])],
            'remarks' => ['nullable', 'string', 'max:5000', Rule::requiredIf(fn () => in_array($request->input('status'), ['rejected', 'returned'], true))],
        ], ['remarks.required' => 'Please enter the remarks; they are shown to the artist.']);
        $remarks = trim((string) ($data['remarks'] ?? '')) ?: null;
        $actorId = $request->user()->id;

        DB::transaction(function () use ($id, $data, $remarks, $actorId) {
            $user = User::query()->whereIn('role_id', self::ARTIST_ROLES)->whereKey($id)->lockForUpdate()->firstOrFail();
            $this->authorizeArtist($user);
            if ((int) $user->verified_status !== 0) {
                throw ValidationException::withMessages(['status' => 'Only pending registrations can be verified, rejected or returned for changes.']);
            }
            $table = ArtistProfileService::TABLES[ArtistProfileService::TYPES[(int) $user->role_id]];
            if (! DB::table($table)->where('user_id', $user->id)->exists()) {
                throw ValidationException::withMessages(['status' => 'Registration details could not be found.']);
            }
            $new = match ($data['status']) {
                'approved' => 1,
                'returned' => 3,
                default => 2,
            };
            // A ZCC must see the artist perform (online / offline) before approving or rejecting.
            ArtistPerformanceService::assertCanDecide((int) $user->id, $new);
            if (in_array($new, [1, 2], true)) {
                ArtistPerformanceService::closeOnDecision((int) $user->id);
            }
            DB::table('users')->where('id', $user->id)->update(['verified_status' => $new, 'updated_by' => $actorId, 'updated_at' => now()]);
            // Rejection: 6-month lock before resubmitting; the 3rd rejection blocks permanently.
            if ($new === 2) {
                RegistrationAttempts::recordRejection((int) $user->id);
            }
            DB::table('artist_status_histories')->insert([
                'user_id' => $user->id, 'registration_type' => (int) $user->role_id, 'old_status' => 0, 'new_status' => $new,
                'remarks' => $remarks, 'created_by' => $actorId, 'updated_by' => $actorId, 'created_at' => now(), 'updated_at' => now(),
            ]);
        });

        [$title, $body] = match ($data['status']) {
            'approved' => ['Your registration has been verified', $remarks ?? 'Your artist profile is now verified and listed on '.config('portal.name').'.'],
            'returned' => ['Changes requested on your registration', $remarks],
            default => ['Your registration was not verified', $remarks],
        };
        $this->notifications->notify($id, $title, $body, $data['status'] === 'approved' ? '/application' : '/profile');

        return $this->ok(['status' => $data['status']], match ($data['status']) {
            'approved' => 'Artist registration verified successfully.',
            'returned' => 'Changes requested. The artist has been informed and can update the profile.',
            default => 'Artist registration rejected successfully.',
        });
    }

    public function callPerformance(Request $request, int $id): JsonResponse
    {
        $this->authorizeArtist(User::query()->whereIn('role_id', self::ARTIST_ROLES)->findOrFail($id));
        $data = $request->validate([
            'mode' => ['required', Rule::in(['physical', 'online'])],
            'date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'time' => ['required', 'date_format:H:i'],
            'art_centre_id' => ['nullable', 'required_if:mode,physical', 'integer'],
            'meeting_link' => ['nullable', 'required_if:mode,online', 'url:https', 'max:2048'],
            'instructions' => ['nullable', 'string', 'max:2000'],
        ], [
            'art_centre_id.required_if' => 'Choose the Performance Centre.',
            'meeting_link.required_if' => 'Enter the online meeting link.',
            'meeting_link.url' => 'Use a full https:// link.',
            'date.after_or_equal' => 'Choose a date and time in the future.',
        ]);
        $r = $this->performances->schedule($id, $data);

        return $this->ok(null, ($r['rescheduled'] ? 'Performance rescheduled.' : 'Artist called for performance.')
            .($r['emailed'] ? ' The artist has been informed by email.' : ' The artist was notified in the app; the email could not be sent.'));
    }

    public function closePerformance(Request $request, int $id, int $callId): JsonResponse
    {
        $this->authorizeArtist(User::query()->whereIn('role_id', self::ARTIST_ROLES)->findOrFail($id));
        $data = $request->validate([
            'status' => ['required', Rule::in(['completed', 'cancelled'])],
            'remarks' => ['nullable', 'required_if:status,cancelled', 'string', 'max:2000'],
        ], ['remarks.required_if' => 'Please enter the reason; it is shown to the artist.']);
        $this->performances->close($id, $callId, $data['status'], trim((string) ($data['remarks'] ?? '')) ?: null);

        return $this->ok(null, $data['status'] === 'completed'
            ? 'Performance marked as completed. You can now decide on the registration.' : 'Performance cancelled.');
    }

    private function documents(array $snapshot): array
    {
        $labels = $this->profiles->fileLabels($snapshot['type']);
        $out = [];
        foreach ($snapshot['files'] ?? [] as $slot => $value) {
            foreach (array_values(array_filter((array) $value)) as $i => $path) {
                $out[] = ['label' => ($labels[$slot] ?? $slot).(is_array($value) ? ' '.($i + 1) : ''), 'url' => $this->uploadUrl($path)];
            }
        }
        foreach ($snapshot['awards'] ?? [] as $a) {
            if (! empty($a['certificate_path'])) {
                $out[] = ['label' => 'Certificate: '.$a['name'], 'url' => $this->uploadUrl($a['certificate_path'])];
            }
        }

        return $out;
    }
}
