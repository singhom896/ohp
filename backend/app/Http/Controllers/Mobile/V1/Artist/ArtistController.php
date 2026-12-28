<?php

namespace App\Http\Controllers\Mobile\V1\Artist;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\ArtistProfileRevision as Revision;
use App\Models\ArtistProfileRevisionEvent as RevisionEvent;
use App\Models\User;
use App\Models\ZonalCulturalCentre;
use App\Services\ArtistPerformanceService;
use App\Services\ArtistProfileService;
use App\Services\ArtistRevisionService;
use App\Services\BookingService;
use App\Services\NotificationService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Throwable;

/**
 * Artist / Group / Organisation accounts (roles 5, 6, 7).
 *
 *   GET  artist/dashboard
 *   GET  artist/application            status, completion, review state
 *   GET  artist/application/details    live profile as label / value rows
 *   GET  artist/application/history    requests and review events
 *   GET  artist/profile                edit form: values, files, awards, options
 *   POST artist/profile                save (multipart); request mode when approved
 *   GET  artist/registration-card
 *   GET  artist/group-members | lookup ; POST ; DELETE {artistId}   (roles 6, 7)
 */
class ArtistController extends MobileController
{
    private const STATUS_LABELS = [0 => 'Under Review', 1 => 'Verified', 2 => 'Not Verified', 3 => 'Changes Requested'];
    public const MEMBER_ROLES = ['Lead Artist', 'Performer', 'Musician', 'Vocalist', 'Dancer', 'Instrumentalist', 'Technician', 'Artist Member'];

    public function __construct(
        private readonly ArtistProfileService $profiles,
        private readonly ArtistRevisionService $revisions,
        private readonly BookingService $bookings,
        private readonly NotificationService $notifications,
    ) {}

    // ------------------------------------------------------------ dashboard

    public function dashboard(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $today = now()->toDateString();
        $m = DB::table('booking_matches as m')->join('booking_requirements as r', 'r.id', '=', 'm.requirement_id')
            ->where('m.artist_id', $user->id)->where('r.status', '!=', 'draft');
        $liveQ = fn ($q) => $q->whereIn('r.status', ['open', 'booked'])->whereDate('r.event_date', '>=', $today);
        $live = $this->profiles->snapshotFor($user);

        return $this->ok([
            'name' => $this->revisions->artistName($user, $live),
            'regno' => $user->regno,
            'type' => self::TYPE_LABELS[(int) $user->role_id] ?? null,
            'role_id' => (int) $user->role_id,
            'verified_status' => (int) $user->verified_status,
            'status_label' => self::STATUS_LABELS[(int) $user->verified_status] ?? 'Under Review',
            'profile_completed' => (bool) $user->profile_completed,
            'completion' => $this->profiles->completion($live),
            'photo' => $this->uploadUrl($live['files']['profile_photo'] ?? $live['files']['institution_logo'] ?? null),
            'zcc_name' => ZccScope::nameFor($user),
            'attempts' => \App\Support\RegistrationAttempts::state($user),
            'stats' => [
                'open_opportunities' => $liveQ(clone $m)->whereNull('m.booking_status')->count(),
                'pending_requests' => $liveQ(clone $m)->whereNotNull('m.invited_at')->where('m.interest', 'pending')->whereNull('m.booking_status')->count(),
                'interested' => (clone $m)->where('m.interest', 'interested')->whereNull('m.booking_status')->count(),
                'confirmed' => (clone $m)->where('m.booking_status', 'confirmed')->count(),
                'completed' => (clone $m)->where('m.booking_status', 'completed')->count(),
                'saved' => (clone $m)->whereNotNull('m.saved_at')->count(),
                'unread_notifications' => DB::table('user_notifications')->where('user_id', $user->id)->whereNull('read_at')->count(),
                'members' => in_array((int) $user->role_id, [6, 7], true) ? DB::table('artist_group_members')->where('group_id', $user->id)->count() : null,
                'available_days' => DB::table('artist_availabilities')->where('user_id', $user->id)->where('status', 'available')->whereDate('day', '>=', $today)->count(),
            ],
            'upcoming' => (clone $m)->where('m.booking_status', 'confirmed')->whereDate('r.event_date', '>=', $today)
                ->orderBy('r.event_date')->limit(5)->get(['r.id', 'r.title', 'r.event_date', 'r.venue', 'r.city'])
                ->map(fn ($r) => ['id' => (int) $r->id, 'title' => $r->title, 'event_date' => substr((string) $r->event_date, 0, 10),
                    'venue' => collect([$r->venue, $r->city])->filter()->implode(', ')]),
            'performance' => in_array((int) $user->verified_status, [0, 3], true)
                ? app(ArtistPerformanceService::class)->open($user->id) : null,
        ]);
    }

    // ---------------------------------------------------------- application

    public function application(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $live = $this->profiles->snapshotFor($user);
        $type = $live['type'];
        $v = $live['values'];
        $approval = $this->revisions->needsApproval($user);
        $pending = $approval ? $this->revisions->pending($user) : null;
        $editable = $approval ? $this->revisions->latestEditable($user) : null;

        $artForms = match ($type) {
            'individual' => array_filter([(int) ($v['art_form_id'] ?? 0)]),
            'group' => array_merge([(int) ($v['primary_art_form_id'] ?? 0)], (array) ($v['other_art_form_ids'] ?? [])),
            default => (array) ($v['art_form_ids'] ?? []),
        };

        return $this->ok([
            'type' => $type,
            'type_label' => ArtistProfileService::TYPE_LABELS[$type],
            'regno' => $user->regno,
            'email' => $user->email,
            'verified_status' => (int) $user->verified_status,
            'status_label' => self::STATUS_LABELS[(int) $user->verified_status] ?? 'Under Review',
            'profile_completed' => (bool) $user->profile_completed,
            'completion' => $this->profiles->completion($live),
            'mode' => $approval ? 'request' : 'direct',
            // The Zonal Cultural Centre of the artist's State / UT ("Under review at ...").
            'zcc_name' => ZccScope::nameFor($user),
            // Rejected registration: 6-month lock, 3 submissions at most.
            'attempts' => \App\Support\RegistrationAttempts::state($user),
            'initial_rejection' => $this->revisions->initialRejection($user),
            'changes_requested' => $this->changesRequested($user),
            'performance' => in_array((int) $user->verified_status, [0, 3], true)
                ? app(ArtistPerformanceService::class)->open($user->id) : null,
            'pending' => $pending ? $this->revisionSummary($pending) : null,
            'draft' => $editable && $editable->status === Revision::STATUS_DRAFT ? $this->revisionSummary($editable) : null,
            'rejected' => $editable && $editable->status === Revision::STATUS_REJECTED ? $this->revisionSummary($editable) : null,
            'profile' => [
                'name' => $this->revisions->artistName($user, $live),
                'photo' => $this->uploadUrl($live['files']['profile_photo'] ?? $live['files']['institution_logo'] ?? null),
                'art_forms' => DB::table('art_forms')->whereIn('id', array_filter($artForms))->pluck('name')->values(),
                'location' => collect([
                    $v['city'] ?? '',
                    DB::table('districts')->where('id', (int) ($v['district_id'] ?? 0))->value('DistrictName'),
                    DB::table('states')->where('id', (int) ($v['state_id'] ?? 0))->value('StateName'),
                ])->filter()->unique()->implode(', '),
            ],
        ]);
    }

    public function details(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $live = $this->profiles->snapshotFor($user);

        return $this->ok([
            'type_label' => ArtistProfileService::TYPE_LABELS[$live['type']],
            'regno' => $user->regno,
            'rows' => collect($this->profiles->compare($live, $live))
                ->map(fn ($r) => ['section' => $r['section'], 'label' => $r['label'], 'value' => $r['after']])->values(),
            'documents' => $this->documents($live),
        ]);
    }

    public function history(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $revisions = Revision::query()->where('user_id', $user->id)->orderByDesc('revision_number')->get();
        $events = RevisionEvent::query()->where('user_id', $user->id)->latest('id')->limit(100)->get();
        $people = User::query()->whereIn('id', array_filter($revisions->pluck('decided_by')->merge($events->pluck('actor_id'))->all()))
            ->pluck('full_name', 'id');
        $numbers = $revisions->pluck('revision_number', 'id');

        // The open (pending / draft / rejected) request compared with the live profile.
        $open = $this->revisions->needsApproval($user)
            ? ($this->revisions->pending($user) ?? $this->revisions->latestEditable($user)) : null;
        $compare = $open ? collect($this->profiles->compare($this->profiles->snapshotFor($user), $open->snapshot))
            ->filter(fn ($r) => $r['status'] !== 'unchanged')->values() : collect();

        return $this->ok([
            'open_request' => $open ? $this->revisionSummary($open) + ['changes' => $compare] : null,
            // Full timeline as the web (registration, review decisions, updates with their changes).
            'timeline' => $this->revisions->timeline($user, (int) $user->id)['events'],
            'revisions' => $revisions->map(fn ($r) => $this->revisionSummary($r) + ['decided_by' => $people[$r->decided_by] ?? null])->values(),
            'events' => $events->map(fn ($e) => [
                'id' => $e->id,
                'action' => $e->action,
                'number' => $numbers[$e->revision_id] ?? null,
                'at' => optional($e->created_at)->toIso8601String(),
                'by' => $e->actor_id === $user->id ? 'You' : ($people[$e->actor_id] ?? ($e->actor_id ? 'Reviewer' : 'System')),
                'remarks' => $e->remarks,
            ])->values(),
        ]);
    }

    // -------------------------------------------------------------- profile

    public function profile(Request $request): JsonResponse
    {
        return $this->ok($this->profilePayload($this->artistUser($request)));
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $approval = $this->revisions->needsApproval($user);
        $action = $request->validate([
            'action' => ['nullable', Rule::in($approval ? ['draft', 'submit'] : ['save'])],
        ])['action'] ?? ($approval ? 'submit' : 'save');

        if ($approval && $this->revisions->pending($user)) {
            return $this->fail('Your update is waiting for review. You can edit again after the decision.', 409, 'update_pending');
        }

        $base = $approval ? $this->revisions->editableSnapshot($user) : $this->profiles->snapshotFor($user);
        // Older builds sent social_links as a list of URLs: turn them into {platform, value} rows.
        $links = $request->input('social_links');
        if (is_array($links) && $links && collect($links)->every(fn ($l) => is_string($l))) {
            $request->merge(['social_links' => \App\Support\SocialLinks::normalize($links)]);
        }
        $data = $this->profiles->validate($request, $user, $base);

        $stored = [];
        try {
            $snapshot = $this->profiles->makeSnapshot($request, $user, $data, $base, $stored);
            if ($approval) {
                $this->revisions->save($user, $base, $snapshot, $action, $request->ip());
            } else {
                $wasCompleted = (bool) $user->profile_completed;
                $wasChangesRequested = (int) $user->verified_status === 3;
                $this->profiles->apply($user, $snapshot, $user->id);
                if ($wasChangesRequested) {
                    $this->resubmit($user);
                }
                // My Application > History: every save before the first approval is recorded too (as the web).
                $this->revisions->recordDirectSave($user, $this->profiles->changesBetween($base, $snapshot), $wasCompleted, $wasChangesRequested, $request->ip());
            }
        } catch (Throwable $e) {
            foreach ($stored as $path) {
                \App\Support\KycStorage::delete($path); // private KYC disk or public_uploads
            }
            throw $e;
        }

        // DPDP: log the declaration / consents given with this save (not for drafts).
        if ($action !== 'draft') {
            app(\App\Services\ConsentService::class)->record($user, \App\Services\ConsentService::fromProfileValues($snapshot['values'], $snapshot['type']), \App\Services\ConsentService::SOURCE_PROFILE, $request);
        }

        $message = match (true) {
            $action === 'draft' => 'Your changes were saved as a draft. Submit them when you are ready.',
            $action === 'submit' => 'Your update was submitted for verification. You will be informed by email.',
            (int) $user->verified_status === 3 => 'Profile updated and sent back to your Zonal Cultural Centre for review.',
            default => 'Profile updated successfully.',
        };

        return $this->ok($this->profilePayload($user->fresh()), $message);
    }

    /** Artist corrected a "changes requested" profile: back to the review queue. */
    private function resubmit(User $user): void
    {
        DB::transaction(function () use ($user) {
            $updated = DB::table('users')->where('id', $user->id)->where('verified_status', 3)
                ->update(['verified_status' => 0, 'updated_by' => $user->id, 'updated_at' => now()]);
            if ($updated) {
                DB::table('artist_status_histories')->insert([
                    'user_id' => $user->id, 'registration_type' => (int) $user->role_id, 'old_status' => 3, 'new_status' => 0,
                    'remarks' => 'Profile corrected by the artist and resubmitted for review.',
                    'created_by' => $user->id, 'updated_by' => $user->id, 'created_at' => now(), 'updated_at' => now(),
                ]);
            }
        });
        $this->notifications->notify($user->id, 'Profile resubmitted for review',
            'Thank you for updating your profile. Your Zonal Cultural Centre will review it again.', '/application');
    }

    private function profilePayload(User $user): array
    {
        $type = $this->profiles->typeFor($user);
        $approval = $this->revisions->needsApproval($user);
        $pending = $approval ? $this->revisions->pending($user) : null;
        $editable = $approval ? $this->revisions->latestEditable($user) : null;
        $snapshot = $pending?->snapshot ?? $editable?->snapshot ?? $this->profiles->snapshotFor($user);
        if (! $pending && $editable) {
            // An older draft may still hold other values for fields that are read-only now.
            $snapshot['values'] = array_merge($snapshot['values'], $this->profiles->lockedValues($user));
        }

        return [
            'type' => $type,
            'type_label' => ArtistProfileService::TYPE_LABELS[$type],
            'regno' => $user->regno,
            'email' => $user->email,
            'mobile_locked' => (bool) ($user->mobile_verified_at && $user->mobile),
            // Same flags under the web names; verified email / mobile are read-only.
            'email_verified' => (bool) $user->email_verified_at,
            'mobile_verified' => (bool) ($user->mobile_verified_at && $user->mobile),
            'verified_status' => $user->verified_status === null ? null : (int) $user->verified_status,
            'changes_requested' => $this->changesRequested($user),
            'profile_completed' => (bool) $user->profile_completed,
            'mode' => $approval ? 'request' : 'direct',
            'locked' => (bool) $pending,
            'pending' => $pending ? $this->revisionSummary($pending) : null,
            'draft' => $editable && $editable->status === Revision::STATUS_DRAFT ? $this->revisionSummary($editable) : null,
            'rejected' => $editable && $editable->status === Revision::STATUS_REJECTED ? $this->revisionSummary($editable) : null,
            'initial_rejection' => $this->revisions->initialRejection($user),
            // Identity details already on record are read-only for the artist.
            'identity_locked' => $this->profiles->lockedIdentityFields($user),
            // Rejected registration: 6-month lock, 3 submissions at most.
            'attempts' => \App\Support\RegistrationAttempts::state($user),
            'zcc_name' => ZccScope::nameFor($user),
            'social_platforms' => $this->socialPlatforms(),
            'social_max' => config('portal.profile.max_social_links'),
            'labels' => collect($this->profiles->fieldLabels($type))->map(fn ($l, $k) => ['field' => $k, 'label' => $l[0], 'section' => $l[1]])->values(),
            'file_labels' => $this->profiles->fileLabels($type),
        ] + $this->profiles->formPayload($snapshot, fn (?string $p) => $this->uploadUrl($p));
    }

    // ---------------------------------------------------- registration card

    public function card(Request $request): JsonResponse
    {
        $user = $this->artistUser($request);
        $a = $this->bookings->artistInfo([$user->id])[$user->id];
        $status = (int) $user->verified_status;
        $approval = DB::table('artist_status_histories')->where('user_id', $user->id)->where('new_status', 1)->latest('id')->first(['created_at', 'created_by']);
        $individual = (int) $user->role_id === 5;

        $zcc = null;
        if ($status === 1) {
            $zccId = ! empty($approval?->created_by)
                ? DB::table('users')->where('id', $approval->created_by)->whereIn('role_id', ZccScope::ROLES)->value('zcc_id') : null;
            $zcc = ($zccId ? ZonalCulturalCentre::query()->whereKey($zccId)->value('name') : null)
                ?? ZonalCulturalCentre::query()->whereIn('id', ZccScope::zccIdsFor($user))->orderBy('position')->value('name');
        }

        return $this->ok([
            'regno' => $user->regno,
            'name' => $individual ? $user->full_name : $a['name'],
            'stage_name' => $individual ? (DB::table('artist_registrations')->where('user_id', $user->id)->value('stage_name') ?: null) : null,
            'holder' => $user->full_name,
            'individual' => $individual,
            'type' => $a['type'],
            // Card colour: Individual green, Artist Group saffron (bhagwa), Organisation white.
            'type_key' => [5 => 'individual', 6 => 'group', 7 => 'organisation'][(int) $user->role_id] ?? 'individual',
            'art_forms' => $a['art_forms'],
            'location' => $a['location'],
            'photo' => $a['photo'],
            'status' => $status,
            'status_label' => $zcc ? "Verified by {$zcc}" : (self::STATUS_LABELS[$status] ?? 'Under Review'),
            'valid' => $status === 1 && (int) $user->active === 1,
            'issued_on' => substr((string) ($approval->created_at ?? $user->created_at), 0, 10),
            'member_since' => substr((string) $user->created_at, 0, 10),
            'verify_url' => $status === 1 ? $this->bookings->frontendUrl('/artist-list/view?id='.$user->id) : null,
        ]);
    }

    // -------------------------------------------------------- group members

    public function members(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $rows = DB::table('artist_group_members')->where('group_id', $group->id)->orderBy('id')->get();
        $info = $this->bookings->artistInfo($rows->pluck('artist_id')->all());

        $isOrg = (int) $group->role_id === 7;

        return $this->ok([
            'group' => ($isOrg ? null : DB::table('artist_group_details')->where('user_id', $group->id)->value('group_name')) ?: ($group->account_name ?: $group->full_name),
            'kind' => $isOrg ? 'organisation' : 'group',
            'verified_only' => $isOrg,
            'items' => $rows->filter(fn ($m) => isset($info[$m->artist_id]))->map(fn ($m) => $this->member($info[$m->artist_id])
                + ['member_role' => $m->member_role, 'added_at' => $this->iso($m->created_at)])->values(),
            'roles' => self::MEMBER_ROLES,
        ]);
    }

    public function lookupMember(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $data = $request->validate(['regno' => ['required', 'string', 'max:50']]);
        $artist = $this->findIndividual($data['regno'], $group);

        return $this->ok(['artist' => $this->member($this->bookings->artistInfo([$artist->id])[$artist->id] ?? [])]);
    }

    public function addMember(Request $request): JsonResponse
    {
        $group = $this->group($request);
        $data = $request->validate([
            'regno' => ['required', 'string', 'max:50'],
            'member_role' => ['required', Rule::in(self::MEMBER_ROLES)],
        ], [], ['regno' => 'Artist Registration ID']);
        $artist = $this->findIndividual($data['regno'], $group);
        $label = (int) $group->role_id === 7 ? 'organisation' : 'group';

        if (DB::table('artist_group_members')->where('group_id', $group->id)->where('artist_id', $artist->id)->exists()) {
            return $this->fail("This artist is already a member of your {$label}.", 422, 'validation_error', ['regno' => ["This artist is already a member of your {$label}."]]);
        }
        DB::table('artist_group_members')->insert([
            'group_id' => $group->id, 'artist_id' => $artist->id, 'member_role' => $data['member_role'],
            'created_at' => now(), 'updated_at' => now(),
        ]);

        return $this->ok(null, "Artist added to your {$label}.", 201);
    }

    public function removeMember(Request $request, int $artistId): JsonResponse
    {
        $group = $this->group($request);
        DB::table('artist_group_members')->where('group_id', $group->id)->where('artist_id', $artistId)->delete();

        return $this->ok(null, 'Member removed from your '.((int) $group->role_id === 7 ? 'organisation' : 'group').'.');
    }

    // ---------------------------------------------------------------------

    private function group(Request $request): User
    {
        return $this->requireRoles($request, [6, 7], 'Members are available to Artist Group and Artist Organisation accounts only.');
    }

    /** Active Individual Artist. A Group (6) may add verified, pending (0) or changes requested (3), not rejected (2); an Organisation (7) verified only. */
    private function findIndividual(string $regno, User $group): User
    {
        $isOrg = (int) $group->role_id === 7;
        $artist = User::query()->where('role_id', 5)->where('active', 1)->whereIn('verified_status', $isOrg ? [1] : [0, 1, 3])
            ->whereRaw('UPPER(regno) = ?', [mb_strtoupper(trim($regno))])->first();
        abort_unless($artist, 404, $isOrg
            ? 'No verified individual artist was found with this Registration ID. Only artists verified by their ZCC can be added.'
            : 'No individual artist was found with this Registration ID. Please check the ID and try again.');

        return $artist;
    }

    private function member(array $a): array
    {
        return collect($a)->only(['id', 'name', 'regno', 'location', 'art_forms', 'photo', 'verified_status'])->all();
    }

    private function changesRequested(User $user): ?string
    {
        return (int) $user->verified_status === 3
            ? DB::table('artist_status_histories')->where('user_id', $user->id)->where('new_status', 3)->latest('id')->value('remarks')
            : null;
    }

    private function revisionSummary(Revision $r): array
    {
        return [
            'id' => $r->id,
            'number' => (int) $r->revision_number,
            'status' => $r->status,
            'submitted_at' => optional($r->submitted_at)->toIso8601String(),
            'decided_at' => optional($r->decided_at)->toIso8601String(),
            'updated_at' => optional($r->updated_at)->toIso8601String(),
            'remarks' => $r->remarks,
        ];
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
