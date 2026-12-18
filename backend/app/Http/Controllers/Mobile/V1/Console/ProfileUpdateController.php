<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\ArtistProfileRevision as Revision;
use App\Models\ArtistProfileRevisionEvent as RevisionEvent;
use App\Models\User;
use App\Services\ArtistProfileService;
use App\Services\ArtistRevisionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Artist profile update requests (module /profile-updates).
 *
 *   GET  console/profile-updates?status=all|submitted|approved|rejected
 *   GET  console/profile-updates/report?date_from&date_to   totals, counts by type, every request
 *   GET  console/profile-updates/{id}             field-by-field comparison
 *   POST console/profile-updates/{id}/decision    { decision: approved|rejected, remarks? }
 */
class ProfileUpdateController extends MobileController
{
    use ConsoleAccess;

    public function __construct(private readonly ArtistProfileService $profiles, private readonly ArtistRevisionService $revisions) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['all', 'submitted', 'approved', 'rejected'])],
            'search' => ['nullable', 'string', 'max:100'],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $base = DB::table('artist_profile_revisions as r')->join('users as u', 'u.id', '=', 'r.user_id')
            ->leftJoin('artist_group_details as ag', 'ag.user_id', '=', 'u.id')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'u.id')
            ->whereIn('r.status', ['submitted', 'approved', 'rejected'])->whereNotNull('r.submitted_at')
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('u.regno', 'ilike', "%{$s}%")
                ->orWhere('u.full_name', 'ilike', "%{$s}%")->orWhere('ag.group_name', 'ilike', "%{$s}%")->orWhere('ai.institution_name', 'ilike', "%{$s}%")));
        $base = $this->scopeArtists($base, 'u');

        $counts = (clone $base)->select('r.status', DB::raw('COUNT(*) as c'))->groupBy('r.status')->pluck('c', 'status');
        $status = $f['status'] ?? 'submitted';
        $page = (clone $base)->when($status !== 'all', fn ($q) => $q->where('r.status', $status))
            ->orderByDesc(DB::raw('COALESCE(r.submitted_at, r.updated_at)'))
            ->paginate($this->perPage($request), ['r.id', 'r.registration_type', 'r.revision_number', 'r.status', 'r.submitted_at', 'r.decided_at', 'r.remarks',
                'u.regno', 'u.verified_status', DB::raw('COALESCE(ag.group_name, ai.institution_name, u.full_name) as artist_name')], 'page', (int) ($f['page'] ?? 1));

        return $this->ok([
            'items' => collect($page->items())->map(fn ($r) => [
                'id' => (int) $r->id,
                'number' => (int) $r->revision_number,
                'artist_name' => $r->artist_name,
                'regno' => $r->regno,
                'type' => self::TYPE_LABELS[(int) $r->registration_type] ?? '—',
                'kind' => (int) $r->verified_status === 2 ? 'Corrected application' : 'Profile update',
                'status' => $r->status,
                'submitted_at' => $this->iso($r->submitted_at),
                'decided_at' => $this->iso($r->decided_at),
                'remarks' => $r->remarks,
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => ['submitted' => (int) ($counts['submitted'] ?? 0), 'approved' => (int) ($counts['approved'] ?? 0), 'rejected' => (int) ($counts['rejected'] ?? 0), 'all' => (int) $counts->sum()],
            'can_decide' => $this->can('/profile-updates', 'edit'),
        ]);
    }

    /** Update Requests report, as the web console's: totals, counts by registration type, and the requests. */
    public function report(Request $request): JsonResponse
    {
        $f = $request->validate([
            'date_from' => ['nullable', 'date'],
            'date_to' => ['nullable', 'date', 'after_or_equal:date_from'],
        ]);
        $base = $this->scopeArtists(DB::table('artist_profile_revisions as r')->join('users as u', 'u.id', '=', 'r.user_id')
            ->leftJoin('artist_group_details as ag', 'ag.user_id', '=', 'u.id')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'u.id')
            ->whereIn('r.status', ['submitted', 'approved', 'rejected'])->whereNotNull('r.submitted_at')
            ->when($f['date_from'] ?? null, fn ($q, $d) => $q->whereDate('r.submitted_at', '>=', $d))
            ->when($f['date_to'] ?? null, fn ($q, $d) => $q->whereDate('r.submitted_at', '<=', $d)), 'u');

        $byType = (clone $base)->select('r.registration_type', 'r.status', DB::raw('COUNT(*) as total'))
            ->groupBy('r.registration_type', 'r.status')->get()
            ->groupBy('registration_type')->map(fn ($rows, $type) => [
                'type' => self::TYPE_LABELS[(int) $type] ?? '—',
                'submitted' => (int) ($rows->firstWhere('status', 'submitted')->total ?? 0),
                'approved' => (int) ($rows->firstWhere('status', 'approved')->total ?? 0),
                'rejected' => (int) ($rows->firstWhere('status', 'rejected')->total ?? 0),
            ])->values();

        $resubmitted = RevisionEvent::query()->where('action', 'resubmitted')
            ->whereIn('user_id', $this->scopeArtists(User::query()->select('users.id')))
            ->when($f['date_from'] ?? null, fn ($q, $d) => $q->whereDate('created_at', '>=', $d))
            ->when($f['date_to'] ?? null, fn ($q, $d) => $q->whereDate('created_at', '<=', $d))->count();

        $rows = (clone $base)->orderBy('r.submitted_at')
            ->get(['r.id', 'u.regno', 'u.email', 'r.registration_type', 'r.revision_number', 'r.status', 'r.submitted_at', 'r.decided_at', 'r.remarks',
                DB::raw('COALESCE(ag.group_name, ai.institution_name, u.full_name) as artist_name')])
            ->map(fn ($r) => [
                'id' => (int) $r->id, 'regno' => $r->regno, 'artist' => $r->artist_name, 'email' => \App\Support\Pii::email($r->email),
                'type' => self::TYPE_LABELS[(int) $r->registration_type] ?? '—', 'request' => (int) $r->revision_number,
                'status' => $r->status, 'submitted_at' => $this->iso($r->submitted_at), 'decided_at' => $this->iso($r->decided_at), 'remarks' => $r->remarks,
            ]);

        return $this->ok([
            'totals' => [
                'approved_profiles' => $this->scopeArtists(User::query()->whereIn('role_id', [5, 6, 7])->where('verified_status', 1))->count(),
                'pending' => $rows->where('status', 'submitted')->count(),
                'approved' => $rows->where('status', 'approved')->count(),
                'rejected' => $rows->where('status', 'rejected')->count(),
                'resubmitted' => $resubmitted,
            ],
            'by_type' => $byType,
            'rows' => $rows->values(),
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $rev = Revision::query()->findOrFail($id);
        abort_if($rev->status === Revision::STATUS_DRAFT, 404);
        $user = User::query()->findOrFail($rev->user_id);
        $this->authorizeArtist($user);
        $current = $this->profiles->snapshotFor($user);
        $rows = collect($this->profiles->compare($current, $rev->snapshot));

        return $this->ok([
            'revision' => [
                'id' => $rev->id, 'number' => (int) $rev->revision_number, 'status' => $rev->status,
                'submitted_at' => optional($rev->submitted_at)->toIso8601String(),
                'decided_at' => optional($rev->decided_at)->toIso8601String(),
                'decided_by' => $rev->decided_by ? User::query()->whereKey($rev->decided_by)->value('full_name') : null,
                'remarks' => $rev->remarks,
            ],
            'artist' => [
                'id' => $user->id, 'name' => $this->revisions->artistName($user, $current), 'regno' => $user->regno,
                'email' => \App\Support\Pii::email($user->email), 'mobile' => \App\Support\Pii::mobile($user->mobile), 'type' => self::TYPE_LABELS[(int) $user->role_id] ?? '—',
            ],
            'changes' => $rows->filter(fn ($r) => $r['status'] !== 'unchanged')->values(),
            'changed' => $rows->where('status', '!=', 'unchanged')->count(),
            // The artist's whole history (registration, profile saves, review decisions, all requests), as the web.
            'all_events' => $this->revisions->timeline($user, (int) $this->user(request())->id)['events'],
            'can_decide' => $rev->status === Revision::STATUS_SUBMITTED && $this->can('/profile-updates', 'edit'),
        ]);
    }

    public function decide(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'decision' => ['required', Rule::in(['approved', 'rejected'])],
            'remarks' => ['nullable', 'string', 'max:5000', Rule::requiredIf(fn () => $request->input('decision') === 'rejected')],
        ], ['remarks.required' => 'Please give the reason for rejection; it is sent to the artist.']);
        $revision = Revision::query()->findOrFail($id);
        $this->authorizeArtist(User::query()->findOrFail($revision->user_id));
        $rev = $this->revisions->decide($revision, $data['decision'], $data['remarks'] ?? null, $request->user(), $request->ip());

        return $this->ok(['status' => $rev->status], $data['decision'] === 'approved'
            ? 'Request verified. The changes are now live and the artist has been informed.'
            : 'Request rejected. The artist has been informed with your remarks.');
    }
}
