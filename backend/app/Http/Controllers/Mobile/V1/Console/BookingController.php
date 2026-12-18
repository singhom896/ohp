<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\BookingRequirement as Requirement;
use App\Models\EngagementPartnerProfile as Profile;
use App\Services\BookingService;
use App\Services\NotificationService;
use App\Support\AccountStatus;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Booking Management (/bookings) and Engagement Partners (/engagement-partners).
 *
 *   GET   console/bookings ; console/bookings/{id} ; POST console/bookings/{id}/status
 *   GET   console/partners ; console/partners/{id}
 *   PATCH console/partners/{id}/status   { active, reason? }
 *   PATCH console/partners/{id}/verify   { verified }
 */
class BookingController extends MobileController
{
    public function __construct(private readonly BookingService $bookings, private readonly NotificationService $notifications) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['open', 'booked', 'closed', 'cancelled'])],
            'search' => ['nullable', 'string', 'max:100'],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $base = DB::table('booking_requirements as r')
            ->leftJoin('engagement_partner_profiles as ep', 'ep.user_id', '=', 'r.organisation_id')
            ->where('r.status', '!=', Requirement::STATUS_DRAFT)
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('r.title', 'ilike', "%{$s}%")
                ->orWhere('r.reference', 'ilike', "%{$s}%")->orWhere('ep.organisation_name', 'ilike', "%{$s}%")));
        $counts = (clone $base)->select('r.status', DB::raw('COUNT(*) as c'))->groupBy('r.status')->pluck('c', 'status');
        $page = (clone $base)->when($f['status'] ?? null, fn ($q, $s) => $q->where('r.status', $s))
            ->orderByDesc('r.published_at')->orderByDesc('r.id')->select('r.id')
            ->paginate($this->perPage($request), ['*'], 'page', (int) ($f['page'] ?? 1));
        $reqs = Requirement::query()->whereIn('id', collect($page->items())->pluck('id'))->get()->keyBy('id');

        return $this->ok([
            'items' => collect($page->items())->map(fn ($row) => $this->bookings->present($reqs[$row->id]))->values(),
            'meta' => $this->meta($page),
            'counts' => ['all' => (int) $counts->sum(), 'open' => (int) ($counts['open'] ?? 0), 'booked' => (int) ($counts['booked'] ?? 0),
                'closed' => (int) ($counts['closed'] ?? 0), 'cancelled' => (int) ($counts['cancelled'] ?? 0)],
            'can_edit' => $this->can('/bookings', 'edit'),
        ]);
    }

    /**
     * Confirmed / completed / cancelled bookings (one row per booked artist), as the
     * web console's Confirmed Bookings page.
     */
    public function confirmed(Request $request): JsonResponse
    {
        $this->bookings->autoComplete();
        $f = $request->validate([
            'booking_status' => ['nullable', Rule::in(['confirmed', 'completed', 'not_performed', 'cancelled'])],
            'search' => ['nullable', 'string', 'max:100'],
            'state_id' => ['nullable', 'integer'],
            'art_form_id' => ['nullable', 'integer'],
            'date_from' => ['nullable', 'date'],
            'date_to' => ['nullable', 'date', 'after_or_equal:date_from'],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $base = DB::table('booking_requirements as r')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'r.organisation_id')
            ->leftJoin('engagement_partner_profiles as ep', 'ep.user_id', '=', 'r.organisation_id')
            ->join('booking_matches as m', 'm.requirement_id', '=', 'r.id')
            ->where('r.status', '!=', Requirement::STATUS_DRAFT)
            ->whereNotNull('m.booking_status')
            ->when($f['state_id'] ?? null, fn ($q, $s) => $q->where('r.state_id', $s))
            ->when($f['art_form_id'] ?? null, fn ($q, $a) => $q->whereExists(fn ($s) => $s->from('booking_requirement_slots as bs')
                ->whereColumn('bs.requirement_id', 'r.id')->whereRaw('bs.art_form_ids @> ?::jsonb', [json_encode([(int) $a])])))
            ->when($f['date_from'] ?? null, fn ($q, $d) => $q->whereDate('r.event_date', '>=', $d))
            ->when($f['date_to'] ?? null, fn ($q, $d) => $q->whereDate('r.event_date', '<=', $d))
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('r.title', 'ilike', "%{$s}%")
                ->orWhere('r.reference', 'ilike', "%{$s}%")->orWhere('ai.institution_name', 'ilike', "%{$s}%")
                ->orWhere('ep.organisation_name', 'ilike', "%{$s}%")));
        $counts = (clone $base)->select('m.booking_status', DB::raw('COUNT(*) as c'))->groupBy('m.booking_status')->pluck('c', 'booking_status');
        $page = (clone $base)->when($f['booking_status'] ?? null, fn ($q, $s) => $q->where('m.booking_status', $s))
            ->orderByDesc('m.booked_at')
            ->select(['m.id as match_id', 'm.artist_id', 'm.booking_status', 'm.confirmed_via', 'm.confirmed_on', 'm.agreed_fee', 'm.booking_remarks', 'm.booked_at',
                'r.id', 'r.reference', 'r.title', 'r.event_date', 'r.organisation_id'])
            ->paginate($this->perPage($request), ['*'], 'page', (int) ($f['page'] ?? 1));
        $artists = $this->bookings->artistInfo(collect($page->items())->pluck('artist_id')->unique()->all());
        $o = $this->bookings->options();

        return $this->ok([
            'items' => collect($page->items())->map(fn ($b) => [
                'match_id' => (int) $b->match_id, 'requirement_id' => (int) $b->id, 'reference' => $b->reference, 'title' => $b->title,
                'event_date' => substr((string) $b->event_date, 0, 10), 'organisation' => $this->bookings->organisationName($b->organisation_id),
                'artist' => $artists[$b->artist_id] ?? null, 'booking_status' => $b->booking_status,
                'confirmed_via' => $b->confirmed_via, 'confirmed_on' => $b->confirmed_on ? substr((string) $b->confirmed_on, 0, 10) : null,
                'agreed_fee' => $b->agreed_fee, 'remarks' => $b->booking_remarks, 'booked_at' => $this->iso($b->booked_at),
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => ['all' => (int) $counts->sum(), 'confirmed' => (int) ($counts['confirmed'] ?? 0),
                'completed' => (int) ($counts['completed'] ?? 0), 'not_performed' => (int) ($counts['not_performed'] ?? 0),
                'cancelled' => (int) ($counts['cancelled'] ?? 0)],
            'options' => ['states' => $o['states'], 'art_forms' => $o['art_forms']],
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $r = Requirement::query()->where('status', '!=', Requirement::STATUS_DRAFT)->findOrFail($id);

        return $this->ok([
            'requirement' => $this->bookings->present($r),
            'organisation' => $this->bookings->partnerInfo($r->organisation_id),
            'matches' => $this->bookings->matchRows($r)->values(),
            'media' => DB::table('booking_media')->where('requirement_id', $r->id)->orderBy('id')->get()
                ->map(fn ($m) => ['id' => $m->id, 'type' => $m->media_type, 'url' => $m->path ? $this->uploadUrl($m->path) : $m->url, 'caption' => $m->caption])->values(),
            'can_edit' => $this->can('/bookings', 'edit'),
        ]);
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $r = Requirement::query()->where('status', '!=', Requirement::STATUS_DRAFT)->findOrFail($id);
        $data = $request->validate([
            'action' => ['required', Rule::in(['close', 'cancel', 'reopen'])],
            'reason' => ['nullable', 'string', 'max:1000', Rule::requiredIf(fn () => $request->input('action') !== 'reopen')],
        ], ['reason.required' => 'Please give the reason; it is recorded on the requirement.']);
        $r = $this->bookings->changeStatus($r, $data['action'], $data['reason'] ?? null, $request->user());

        return $this->ok($this->bookings->present($r), 'Requirement status updated.');
    }

    // ------------------------------------------------- engagement partners

    public function partners(Request $request): JsonResponse
    {
        $f = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['active', 'suspended', 'revoked', 'verified', 'unverified', 'incomplete'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $base = DB::table('users as u')->join('engagement_partner_profiles as p', 'p.user_id', '=', 'u.id')
            ->where('u.role_id', Profile::ROLE)
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('p.organisation_name', 'ilike', "%{$s}%")
                ->orWhere('p.contact_person', 'ilike', "%{$s}%")->orWhere('u.email', 'ilike', "%{$s}%")->orWhere('u.regno', 'ilike', "%{$s}%")));
        $isActive = fn ($q) => AccountStatus::visible($q->where('u.active', 1), 'u');
        $isSuspended = fn ($q) => $q->where(fn ($w) => $w->where(fn ($a) => $a->where('u.active', '!=', 1)->where(fn ($r) => $r->whereNull('u.account_status')->orWhere('u.account_status', '!=', AccountStatus::REVOKED)))
            ->orWhere(fn ($s) => AccountStatus::suspended($s, 'u')));
        $counts = [
            'all' => (clone $base)->count(),
            'active' => $isActive(clone $base)->count(),
            'suspended' => $isSuspended(clone $base)->count(),
            'revoked' => (clone $base)->where('u.account_status', AccountStatus::REVOKED)->count(),
            'verified' => (clone $base)->whereNotNull('p.verified_at')->count(),
            'incomplete' => (clone $base)->whereNull('p.completed_at')->count(),
        ];
        $page = (clone $base)->when($f['status'] ?? null, fn ($q, $s) => match ($s) {
            'active' => $isActive($q),
            'suspended' => $isSuspended($q),
            'revoked' => $q->where('u.account_status', AccountStatus::REVOKED),
            'verified' => $q->whereNotNull('p.verified_at'),
            'unverified' => $q->whereNull('p.verified_at'),
            'incomplete' => $q->whereNull('p.completed_at'),
        })->leftJoin('states as s', 's.id', '=', 'p.state_id')->orderByDesc('u.id')
            ->paginate($this->perPage($request), ['u.id', 'u.regno', 'u.email', 'u.mobile', 'u.active', 'u.account_status', 'u.account_status_until', 'u.created_at', 'p.organisation_name', 'p.partner_type',
                'p.contact_person', 'p.city', 's.StateName as state', 'p.completed_at', 'p.verified_at', 'p.logo_path'], 'page', (int) ($f['page'] ?? 1));

        return $this->ok([
            'items' => collect($page->items())->map(fn ($p) => [
                'id' => (int) $p->id, 'regno' => $p->regno, 'organisation' => $p->organisation_name, 'type' => $p->partner_type,
                'contact_person' => $p->contact_person, 'email' => \App\Support\Pii::email($p->email), 'mobile' => \App\Support\Pii::mobile($p->mobile),
                'location' => collect([$p->city, $p->state])->filter()->implode(', '), 'logo' => $this->uploadUrl($p->logo_path),
                'active' => (int) $p->active === 1, 'account_status' => AccountStatus::effective($p), 'complete' => $p->completed_at !== null, 'verified' => $p->verified_at !== null,
                'registered_at' => $this->iso($p->created_at),
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => $counts,
            'can_edit' => $this->can('/engagement-partners', 'edit'),
        ]);
    }

    public function partner(int $id): JsonResponse
    {
        $u = DB::table('users')->where('id', $id)->where('role_id', Profile::ROLE)->first();
        abort_unless($u, 404, 'Engagement Partner not found.');
        $p = Profile::query()->where('user_id', $id)->firstOrFail();
        $m = DB::table('booking_matches as m')->join('booking_requirements as r', 'r.id', '=', 'm.requirement_id')
            ->where('r.organisation_id', $id)->where('r.status', '!=', 'draft');

        return $this->ok([
            'account' => ['id' => $u->id, 'regno' => $u->regno, 'email' => \App\Support\Pii::email($u->email), 'mobile' => \App\Support\Pii::mobile($u->mobile),
                'active' => (int) $u->active === 1, 'registered_at' => $this->iso($u->created_at), 'last_login_at' => $this->iso($u->last_login_at), 'account_status' => AccountStatus::effective($u)],
            'profile' => [
                'organisation_name' => $p->organisation_name, 'partner_type' => $p->partner_type, 'contact_person' => $p->contact_person,
                'designation' => $p->designation, 'description' => $p->description, 'address' => \App\Support\Pii::text($p->address),
                'state' => DB::table('states')->where('id', $p->state_id)->value('StateName'),
                'district' => DB::table('districts')->where('id', $p->district_id)->value('DistrictName'),
                'city' => $p->city, 'pincode' => $p->pincode, 'official_email' => \App\Support\Pii::email($p->official_email), 'contact_number' => \App\Support\Pii::mobile($p->contact_number),
                'website' => $p->website, 'logo' => $this->uploadUrl($p->logo_path), 'document' => $this->uploadUrl($p->document_path),
                'document_name' => $p->document_name, 'document_no' => \App\Support\Pii::idNumber($p->document_no), 'completion' => $p->completion(), 'complete' => $p->completed_at !== null,
                'verified' => $p->verified_at !== null,
            ],
            'stats' => [
                'opportunities' => DB::table('booking_requirements')->where('organisation_id', $id)->where('status', '!=', 'draft')->count(),
                'artists_reached' => (clone $m)->distinct()->count('m.artist_id'),
                'requests_sent' => (clone $m)->whereNotNull('m.invited_at')->count(),
                'bookings' => (clone $m)->whereIn('m.booking_status', ['confirmed', 'completed'])->count(),
                'completed' => (clone $m)->where('m.booking_status', 'completed')->count(),
            ],
            'opportunities' => Requirement::query()->where('organisation_id', $id)->where('status', '!=', 'draft')
                ->orderByDesc('event_date')->limit(50)->get()->map(fn ($r) => $this->bookings->present($r))->values(),
            'can_edit' => $this->can('/engagement-partners', 'edit'),
        ]);
    }

    public function partnerStatus(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'active' => ['required', 'boolean'],
            'reason' => ['nullable', 'string', 'max:500', Rule::requiredIf(fn () => ! $request->boolean('active'))],
        ], ['reason.required' => 'Please give the reason for suspending the account.']);
        $updated = DB::table('users')->where('id', $id)->where('role_id', Profile::ROLE)
            ->update(['active' => $data['active'] ? 1 : 0, 'updated_by' => $request->user()->id, 'updated_at' => now()]);
        abort_unless($updated, 404, 'Engagement Partner not found.');
        $this->notifications->notify($id, $data['active'] ? 'Your account has been activated' : 'Your account has been suspended', $data['reason'] ?? null);

        return $this->ok(['active' => (bool) $data['active']], $data['active'] ? 'Account activated.' : 'Account suspended. The partner can no longer sign in.');
    }

    public function partnerVerify(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['verified' => ['required', 'boolean']]);
        $p = Profile::query()->where('user_id', $id)->firstOrFail();
        if ($data['verified'] && ! $p->completed_at) {
            return $this->fail('The partner has not completed the organisation profile yet.', 422, 'profile_incomplete');
        }
        $p->update(['verified_at' => $data['verified'] ? now() : null, 'verified_by' => $data['verified'] ? $request->user()->id : null]);
        if ($data['verified']) {
            $this->notifications->notify($id, 'Your organisation is now a Verified Engagement Partner', 'Artists see the verified badge on your opportunities.');
        }

        return $this->ok(['verified' => (bool) $data['verified']], $data['verified'] ? 'Partner marked as verified.' : 'Verification removed.');
    }
}
