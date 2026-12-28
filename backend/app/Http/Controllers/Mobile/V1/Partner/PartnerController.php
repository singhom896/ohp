<?php

namespace App\Http\Controllers\Mobile\V1\Partner;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Http\Controllers\Mobile\V1\Partner\Concerns\PartnerAccess;
use App\Models\BookingMatch;
use App\Models\BookingRequirement as Requirement;
use App\Models\EngagementPartnerProfile as Profile;
use App\Models\User;
use App\Services\ArtistCalendarService;
use App\Services\ArtistProfileService;
use App\Services\BookingService;
use App\Support\RegisteredLocation;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/**
 * Engagement Partner workspace (role 11).
 *
 *   GET  partner/dashboard
 *   GET  partner/profile ; POST partner/profile (multipart)
 *   GET  partner/artists ; artists/{id} ; artists/{id}/calendar
 *   GET  partner/shortlist ; POST partner/shortlist ; DELETE partner/shortlist/{artistId}
 *   GET  partner/engagements ; partner/bookings ; partner/reports
 */
class PartnerController extends MobileController
{
    use PartnerAccess;

    private const TYPES = ['individual' => 5, 'group' => 6, 'organisation' => 7];

    public function __construct(private readonly BookingService $bookings, private readonly ArtistProfileService $profiles) {}

    // ------------------------------------------------------------ dashboard

    public function dashboard(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $profile = $this->profileOf($partner);
        $today = now()->toDateString();
        $reqs = Requirement::query()->where('organisation_id', $partner->id);
        $matches = $this->matchBase($partner->id);

        $upcoming = (clone $matches)->where('booking_matches.booking_status', 'confirmed')->whereDate('r.event_date', '>=', $today)
            ->orderBy('r.event_date')->limit(5)->get(['booking_matches.*', 'r.title', 'r.reference', 'r.event_date', 'r.venue', 'r.id as rid']);
        $responses = (clone $matches)->whereNotNull('booking_matches.responded_at')->orderByDesc('booking_matches.responded_at')->limit(6)
            ->get(['booking_matches.*', 'r.title', 'r.reference', 'r.event_date', 'r.id as rid']);
        $info = $this->bookings->artistInfo($upcoming->pluck('artist_id')->merge($responses->pluck('artist_id'))->unique()->all());
        $row = fn ($m) => [
            'requirement_id' => $m->rid, 'title' => $m->title, 'reference' => $m->reference,
            'event_date' => substr((string) $m->event_date, 0, 10), 'venue' => $m->venue ?? null,
            'artist' => $info[$m->artist_id]['name'] ?? '—', 'artist_id' => $m->artist_id,
        ] + $this->bookings->matchState($m);

        return $this->ok([
            'organisation' => $profile->organisation_name,
            'partner_type' => $profile->partner_type,
            'regno' => $partner->regno,
            'logo' => $this->uploadUrl($profile->logo_path),
            'profile' => ['completion' => $profile->completion(), 'complete' => $profile->completed_at !== null, 'verified' => $profile->verified_at !== null],
            'can_post' => $this->canPost($partner),
            'stats' => [
                'opportunities' => (clone $reqs)->where('status', '!=', 'draft')->count(),
                'live' => (clone $reqs)->whereIn('status', ['open', 'booked'])->whereDate('event_date', '>=', $today)->count(),
                'drafts' => (clone $reqs)->where('status', 'draft')->count(),
                'requests_sent' => (clone $matches)->whereNotNull('booking_matches.invited_at')->count(),
                'awaiting' => (clone $matches)->whereNotNull('booking_matches.invited_at')->where('booking_matches.interest', 'pending')->whereNull('booking_matches.booking_status')->count(),
                'interested' => (clone $matches)->where('booking_matches.interest', 'interested')->count(),
                'confirmed' => (clone $matches)->where('booking_matches.booking_status', 'confirmed')->count(),
                'completed' => (clone $matches)->where('booking_matches.booking_status', 'completed')->count(),
                'shortlisted' => DB::table('partner_shortlists')->where('partner_id', $partner->id)->count(),
                'unread_notifications' => DB::table('user_notifications')->where('user_id', $partner->id)->whereNull('read_at')->count(),
            ],
            'upcoming' => $upcoming->map($row)->values(),
            'responses' => $responses->map($row)->values(),
        ]);
    }

    // -------------------------------------------------------------- profile

    public function profile(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request)->loadMissing('role');

        return $this->ok($this->profilePayload($this->profileOf($partner), $partner) + [
            'options' => [
                'partner_types' => Profile::TYPES,
                'social_platforms' => $this->socialPlatforms(),
                'social_max' => config('portal.profile.max_social_links'),
                'genders' => collect(genderOptions())->map(fn ($l, $v) => ['value' => (string) $v, 'label' => $l])->values(),
                'states' => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
                'districts' => DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
                    ->orderBy('d.DistrictName')->get(['d.id', 's.id as state_id', 'd.DistrictName as name']),
            ],
        ]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $profile = $this->profileOf($partner);
        $final = $request->input('action', 'save') === 'save';
        // State / UT and District given at registration are kept as they are.
        $request->merge(RegisteredLocation::locked($partner));
        $stateCode = DB::table('states')->where('id', $request->integer('state_id'))->value('StateCode');
        $req = $final ? 'required' : 'nullable';
        $emailLocked = $partner->email_verified_at && $partner->email;
        $mobileLocked = $partner->mobile_verified_at && $partner->mobile;
        // social_links [{platform, value}] (older builds: facebook / instagram / twitter / youtube).
        $this->prepareSocialLinks($request);
        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);

        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:100', "regex:/^[\pL\pM\s.'-]+$/u"],
            'last_name' => ['required', 'string', 'max:100', "regex:/^[\pL\pM\s.'-]+$/u"],
            'gender' => ['nullable', Rule::in(array_map('strval', array_keys(genderOptions())))],
            'email' => $emailLocked
                ? ['required', Rule::in([mb_strtolower((string) $partner->email)])]
                : ['required', 'email:rfc', 'max:255', Rule::unique('users', 'email')->ignore($partner->id)],
            'mobile' => $mobileLocked
                ? ['required', Rule::in([(string) $partner->mobile])]
                : ['required', 'regex:/^[6-9][0-9]{9}$/', Rule::unique('users', 'mobile')->ignore($partner->id)],
            'organisation_name' => ['required', 'string', 'max:200', "regex:/^[\pL\pM\pN\s&.,'()\/-]+$/u"],
            'partner_type' => ['required', Rule::in(Profile::TYPES)],
            'designation' => ['nullable', 'string', 'max:100'],
            'state_id' => [$req, 'integer', Rule::exists('states', 'id')],
            'district_id' => [$req, 'integer', Rule::exists('districts', 'id')->where('StateCode', $stateCode ?? -1)],
            'city' => [$req, 'string', 'max:100'],
            'pincode' => [$req, 'regex:/^[1-9][0-9]{5}$/'],
            'remove_logo' => ['nullable', 'boolean'],
            'remove_document' => ['nullable', 'boolean'],
            // DPDP Declaration & Consent (optional here so older app builds keep working; the web requires them).
            'declaration' => ['nullable', 'boolean'],
            'privacy' => ['nullable', 'boolean'],
        ] + Profile::organisationRules($final)
          + Profile::documentRules($final, (bool) $profile->document_path && ! $request->boolean('remove_document')), Profile::MESSAGES + [
            'first_name.regex' => 'First name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'last_name.regex' => 'Last name can only contain letters, spaces, dots, hyphens and apostrophes.',
            'organisation_name.regex' => 'Organisation name contains characters that are not allowed.',
            'email.in' => 'Your login email is verified and cannot be changed.',
            'email.unique' => 'This email address is already registered.',
            'mobile.in' => 'Your login mobile number is verified and cannot be changed.',
            'mobile.unique' => 'This mobile number is already registered.',
            'mobile.regex' => 'Enter a valid 10-digit Indian mobile number.',
            'pincode.regex' => 'Enter a valid 6-digit PIN code.',
            'district_id.exists' => 'Select a district of the selected State / UT.',
        ], [
            'first_name' => 'first name', 'last_name' => 'last name', 'email' => 'login email', 'mobile' => 'login mobile number',
            'state_id' => 'State / UT', 'district_id' => 'district', 'pincode' => 'PIN code', 'official_email' => 'official email',
            'contact_number' => 'contact number', 'description' => 'organisation description', 'address' => 'registered address',
        ]);

        $squash = fn ($v) => is_string($v) ? (trim(preg_replace('/\s+/', ' ', $v)) ?: null) : $v;
        $first = $squash($data['first_name']);
        $last = $squash($data['last_name']);
        $old = [];
        $stored = [];

        try {
            DB::transaction(function () use ($request, $profile, $partner, $data, $squash, $first, $last, $emailLocked, $mobileLocked, &$old, &$stored) {
                $values = collect($data)->only([
                    'organisation_name', 'partner_type', 'designation', 'address', 'state_id', 'district_id', 'city', 'pincode',
                    'official_email', 'contact_number', 'website', 'document_name', 'document_no',
                ])->map($squash)->all();
                $values['description'] = isset($data['description']) ? (trim($data['description']) ?: null) : null;
                $values['contact_person'] = trim("$first $last");
                $values += Profile::socialValues($data);
                foreach (['logo' => 'logo_path', 'document' => 'document_path'] as $field => $column) {
                    if ($request->hasFile($field) || $request->boolean("remove_{$field}")) {
                        $old[] = $profile->{$column};
                        $values[$column] = $request->hasFile($field) ? ($stored[] = Profile::storeUpload($request->file($field), $field === 'document')) : null;
                    }
                }
                $profile->fill($values);
                $profile->completed_at = $profile->isComplete() ? ($profile->completed_at ?? now()) : null;
                $profile->save();

                $partner->forceFill([
                    'firstname' => $first, 'lastname' => $last, 'full_name' => trim("$first $last"),
                    'gender' => filled($data['gender'] ?? null) ? $data['gender'] : null,
                    'email' => $emailLocked ? $partner->email : $data['email'],
                    'mobile' => $mobileLocked ? $partner->mobile : $data['mobile'],
                    'account_name' => $profile->organisation_name, 'organisation_type' => $profile->partner_type,
                    'designation' => $profile->designation,
                    'state' => $profile->state_id, 'district' => $profile->district_id,
                    'region_id' => $profile->state_id ? ZccScope::regionForState((int) $profile->state_id) : $partner->region_id,
                    'city' => $profile->city, 'pincode' => $profile->pincode, 'address' => $profile->address,
                    'profile_completed' => $profile->completed_at ? 1 : 0,
                    'updated_by' => $partner->id,
                ])->save();
            });
        } catch (\Throwable $e) {
            collect($stored)->each(fn ($p) => \App\Support\KycStorage::delete($p));
            throw $e;
        }
        collect($old)->filter()->each(fn ($p) => \App\Support\KycStorage::delete($p));

        // DPDP: log the declaration / Privacy Policy consent when the app sends them.
        app(\App\Services\ConsentService::class)->record($partner, array_filter([
            'accuracy' => $request->boolean('declaration') ? true : null,
            'privacy_notice' => $request->boolean('privacy') ? true : null,
        ]), \App\Services\ConsentService::SOURCE_PROFILE, $request);
        if ($request->boolean('privacy') && ! $partner->privacy_accepted_at) {
            $partner->forceFill(['privacy_accepted_at' => now(), 'policy_version' => config('app.policy_version')])->save();
        }
        $profile->refresh();

        return $this->ok($this->profilePayload($profile, $partner->refresh()->loadMissing('role')), $profile->completed_at
            ? 'Your profile has been updated successfully.'
            : 'Progress saved. Complete the remaining required fields to post opportunities.');
    }

    private function profilePayload(Profile $p, User $u): array
    {
        $first = (string) $u->firstname;
        $last = (string) $u->lastname;
        $contact = trim((string) $p->contact_person);
        if ($contact !== '' && mb_strtolower($contact) !== mb_strtolower(trim("$first $last"))) {
            $parts = preg_split('/\s+/', $contact);
            $last = count($parts) > 1 ? array_pop($parts) : '';
            $first = implode(' ', $parts);
        }

        return [
            'profile' => [
                'first_name' => $first, 'last_name' => $last, 'gender' => $u->gender !== null ? (string) $u->gender : '',
                'email' => $u->email, 'mobile' => $u->mobile,
                'organisation_name' => $p->organisation_name, 'partner_type' => $p->partner_type,
                'designation' => $p->designation, 'description' => $p->description, 'address' => $p->address,
                'state_id' => $p->state_id ? (string) $p->state_id : '', 'district_id' => $p->district_id ? (string) $p->district_id : '',
                'city' => $p->city, 'pincode' => $p->pincode, 'official_email' => $p->official_email, 'contact_number' => $p->contact_number,
                'website' => $p->website, 'contact_person' => $p->contact_person,
                'logo' => $this->uploadUrl($p->logo_path), 'document' => $this->uploadUrl($p->document_path),
                'document_name' => $p->document_name, 'document_no' => $p->document_no,
            ] + $this->socialPayload($p->social_links ?? []),
            'account' => [
                'regno' => $u->regno, 'role' => $u->role?->name,
                'email_locked' => (bool) ($u->email_verified_at && $u->email),
                'mobile_locked' => (bool) ($u->mobile_verified_at && $u->mobile),
                // Same flags under the web names.
                'email_verified' => (bool) ($u->email_verified_at && $u->email),
                'mobile_verified' => (bool) ($u->mobile_verified_at && $u->mobile),
            ],
            'social_links' => \App\Support\SocialLinks::normalize($p->social_links ?? []),
            // DPDP Declaration & Consent as last given (consent log).
            'consents' => (function () use ($u) {
                $c = app(\App\Services\ConsentService::class)->current($u->id);

                return ['declaration' => $c['accuracy'] ?? false, 'privacy' => $c['privacy_notice'] ?? (bool) $u->privacy_accepted_at];
            })(),
            // Read-only fields: State / UT and District given at registration.
            'location_locked' => array_keys(RegisteredLocation::locked($u)),
            'completion' => $p->completion(),
            'complete' => $p->completed_at !== null,
            'verified' => $p->verified_at !== null,
            'missing' => collect(Profile::REQUIRED)->reject(fn ($f) => filled($p->{$f}))->values(),
        ];
    }

    // -------------------------------------------------------- find artists

    public function artists(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $f = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'type' => ['nullable', Rule::in(array_keys(self::TYPES))],
            'art_form' => ['nullable', 'integer'],
            'sub_art_form' => ['nullable', 'integer'],
            'state_id' => ['nullable', 'integer'],
            'district_id' => ['nullable', 'integer'],
            'accreditation' => ['nullable', Rule::in(['accredited', 'all'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $csv = fn (string $col, int $id) => ["(',' || REPLACE(COALESCE({$col}, ''), ' ', '') || ',') LIKE ?", ["%,{$id},%"]];

        $q = DB::table('users as u')
            ->leftJoin('artist_registrations as ar', fn ($j) => $j->on('ar.user_id', '=', 'u.id')->where('u.role_id', 5))
            ->leftJoin('artist_group_details as ag', fn ($j) => $j->on('ag.user_id', '=', 'u.id')->where('u.role_id', 6))
            ->leftJoin('artist_institution_details as ai', fn ($j) => $j->on('ai.user_id', '=', 'u.id')->where('u.role_id', 7))
            ->whereIn('u.role_id', array_values(self::TYPES))->where('u.active', 1)->where(fn ($q) => \App\Support\AccountStatus::visible($q, 'u'))
            ->when(($f['accreditation'] ?? 'accredited') === 'accredited',
                fn ($w) => $w->where('u.verified_status', 1), fn ($w) => $w->whereIn('u.verified_status', [0, 1]))
            ->where(fn ($w) => $w->whereNotNull('ar.id')->orWhereNotNull('ag.id')->orWhereNotNull('ai.id'))
            ->when($f['type'] ?? null, fn ($w, $t) => $w->where('u.role_id', self::TYPES[$t]))
            ->when($f['state_id'] ?? null, fn ($w, $v) => $w->where('u.state', $v))
            ->when($f['district_id'] ?? null, fn ($w, $v) => $w->where('u.district', $v))
            ->when($f['search'] ?? null, fn ($w, $s) => $w->where(fn ($x) => $x
                ->where('u.full_name', 'ilike', "%{$s}%")->orWhere('ar.stage_name', 'ilike', "%{$s}%")
                ->orWhere('ag.group_name', 'ilike', "%{$s}%")->orWhere('ai.institution_name', 'ilike', "%{$s}%")
                ->orWhere('u.regno', 'ilike', "%{$s}%")->orWhere('u.city', 'ilike', "%{$s}%")))
            ->when($f['art_form'] ?? null, function ($w, $id) use ($csv) {
                [$s1, $b1] = $csv('ag.art_form_id', (int) $id);
                [$s2, $b2] = $csv('ai.art_form_id', (int) $id);
                $w->where(fn ($x) => $x->where('ar.art_form_id', $id)->orWhere('ag.primary_art_form_id', $id)->orWhereRaw($s1, $b1)->orWhereRaw($s2, $b2));
            })
            ->when($f['sub_art_form'] ?? null, fn ($w, $id) => $w->whereRaw("(',' || COALESCE(ar.subgenre_ids, '') || ',') LIKE ?", ['%,'.(int) $id.',%']));

        $page = $q->orderByDesc('u.id')->select('u.id')->paginate($this->perPage($request, 15), ['*'], 'page', (int) ($f['page'] ?? 1));
        $ids = collect($page->items())->pluck('id')->all();
        $info = $this->bookings->artistInfo($ids);
        $short = DB::table('partner_shortlists')->where('partner_id', $partner->id)->whereIn('artist_id', $ids)->pluck('artist_id')->flip();

        return $this->ok([
            'items' => collect($ids)->filter(fn ($id) => isset($info[$id]))
                ->map(fn ($id) => $this->card($info[$id]) + ['shortlisted' => isset($short[$id])])->values(),
            'meta' => $this->meta($page),
            'options' => $this->searchOptions(),
        ]);
    }

    public function artist(Request $request, int $id): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $info = $this->bookings->artistInfo([$id])[$id] ?? null;
        abort_unless($info && in_array($info['role_id'], self::TYPES, true), 404, 'Artist not found.');
        $user = User::query()->where('id', $id)->where('active', 1)->first();
        abort_unless($user && \App\Support\AccountStatus::effective($user) === 'active', 404, 'Artist not found.');

        $engagements = BookingMatch::query()->join('booking_requirements as r', 'r.id', '=', 'booking_matches.requirement_id')
            ->where('r.organisation_id', $partner->id)->where('booking_matches.artist_id', $id)
            ->orderByDesc('r.event_date')->get(['booking_matches.*', 'r.title', 'r.reference', 'r.event_date', 'r.id as rid']);
        $contactOk = $engagements->contains(fn ($m) => $m->interest === 'interested' || $m->booking_status !== null);
        $short = DB::table('partner_shortlists')->where('partner_id', $partner->id)->where('artist_id', $id)->first();
        $ratings = DB::table('booking_matches')->where('artist_id', $id)->whereNotNull('rating');

        // Public profile facts from the live profile (only fields marked public on the website are shown there;
        // the partner sees the same sections: about, art form, languages, links, awards).
        $snap = $this->profiles->snapshotFor($user);
        $public = ! empty($snap['values']['public_profile']);
        // Without public-profile consent only the basic card (name, art forms, location) is shown.
        $v = $public ? $snap['values'] : [];
        if (! $public) {
            $snap['awards'] = [];
        }
        $about = $v['biography'] ?? $v['group_description'] ?? $v['institution_description'] ?? null;
        $langs = array_filter(array_map('intval', (array) ($v['language_ids'] ?? [])));

        return $this->ok([
            'artist' => $this->card($info, $contactOk) + [
                'about' => $about,
                'languages' => $langs ? DB::table('art_languages')->whereIn('id', $langs)->orderBy('sort_order')->orderBy('name')->pluck('name') : [],
                // Performance links, then social media as clickable URLs (handles become profile links, as the public site).
                'links' => array_values(array_filter(array_merge((array) ($v['portfolio_links'] ?? []),
                    array_map(fn ($r) => \App\Support\SocialLinks::url($r), \App\Support\SocialLinks::normalize($v['social_links'] ?? []))))),
                'awards' => collect($snap['awards'])->map(fn ($a) => ['name' => $a['name'], 'year' => $a['year']])->values(),
                'completed_performances' => DB::table('booking_matches')->where('artist_id', $id)->where('booking_status', 'completed')->count(),
                'average_rating' => ($avg = (clone $ratings)->avg('rating')) ? round((float) $avg, 1) : null,
                'ratings' => (clone $ratings)->count(),
            ],
            'shortlisted' => (bool) $short,
            'shortlist_note' => $short->note ?? null,
            'engagements' => $engagements->map(fn ($m) => [
                'requirement_id' => $m->rid, 'title' => $m->title, 'reference' => $m->reference,
                'event_date' => substr((string) $m->event_date, 0, 10),
            ] + $this->bookings->matchState($m))->values(),
        ]);
    }

    public function artistCalendar(Request $request, ArtistCalendarService $calendar, int $id): JsonResponse
    {
        $this->partnerUser($request);
        $data = $request->validate(['month' => ['nullable', 'date_format:Y-m']]);
        abort_unless(DB::table('users')->where('id', $id)->whereIn('role_id', array_values(self::TYPES))->where('active', 1)->exists(), 404, 'Artist not found.');
        [$from, $to] = $calendar->range($data['month'] ?? null);

        return $this->ok([
            'month' => substr($from, 0, 7),
            'today' => now()->toDateString(),
            'last_day' => ArtistCalendarService::lastDay(),
            'days' => $calendar->days($id, $from, $to)->map(fn ($d) => ['date' => $d['date'], 'status' => $d['status']])->values(),
            'booked' => $calendar->bookedDates($id, $from, $to),
        ]);
    }

    public function shortlist(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $rows = DB::table('partner_shortlists')->where('partner_id', $partner->id)->orderByDesc('id')->get();
        $info = $this->bookings->artistInfo($rows->pluck('artist_id')->all());

        return $this->ok([
            'items' => $rows->filter(fn ($s) => isset($info[$s->artist_id]))
                ->map(fn ($s) => $this->card($info[$s->artist_id]) + ['note' => $s->note, 'shortlisted_at' => $this->iso($s->created_at)])->values(),
        ]);
    }

    public function addToShortlist(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $data = $request->validate(['artist_id' => ['required', 'integer'], 'note' => ['nullable', 'string', 'max:500']]);
        abort_unless(DB::table('users')->where('id', $data['artist_id'])->whereIn('role_id', self::TYPES)->where('active', 1)->exists(), 404, 'Artist not found.');
        DB::table('partner_shortlists')->updateOrInsert(
            ['partner_id' => $partner->id, 'artist_id' => $data['artist_id']],
            ['note' => $data['note'] ?? null, 'updated_at' => now(), 'created_at' => now()],
        );

        return $this->ok(['shortlisted' => true], 'Artist added to your shortlist.');
    }

    public function removeFromShortlist(Request $request, int $artistId): JsonResponse
    {
        $partner = $this->partnerUser($request);
        DB::table('partner_shortlists')->where('partner_id', $partner->id)->where('artist_id', $artistId)->delete();

        return $this->ok(['shortlisted' => false], 'Artist removed from your shortlist.');
    }

    // -------------------------------------------------- engagements/bookings

    public function engagements(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['awaiting', 'accepted', 'declined', 'booked', 'all'])],
            'source' => ['nullable', Rule::in(['invited', 'matched', 'all'])],
            'requirement_id' => ['nullable', 'integer'],
            'search' => ['nullable', 'string', 'max:100'],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $source = $f['source'] ?? 'invited';
        $base = $this->matchBase($partner->id)
            ->when($source === 'invited', fn ($q) => $q->whereNotNull('booking_matches.invited_at'))
            ->when($source === 'matched', fn ($q) => $q->whereNull('booking_matches.invited_at'))
            ->when($f['requirement_id'] ?? null, fn ($q, $id) => $q->where('r.id', $id))
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('r.title', 'ilike', "%{$s}%")->orWhere('r.reference', 'ilike', "%{$s}%")));
        $filters = [
            'awaiting' => fn ($q) => $q->where('booking_matches.interest', 'pending')->whereNull('booking_matches.booking_status'),
            'accepted' => fn ($q) => $q->where('booking_matches.interest', 'interested')->whereNull('booking_matches.booking_status'),
            'declined' => fn ($q) => $q->where('booking_matches.interest', 'not_available'),
            'booked' => fn ($q) => $q->whereNotNull('booking_matches.booking_status'),
        ];
        $counts = collect($filters)->map(fn ($fn) => $fn(clone $base)->count())->all() + ['all' => (clone $base)->count()];
        $status = $f['status'] ?? 'all';
        $q = $status !== 'all' ? $filters[$status](clone $base) : clone $base;
        $page = $q->orderByDesc(DB::raw('COALESCE(booking_matches.responded_at, booking_matches.invited_at, booking_matches.created_at)'))
            ->paginate($this->perPage($request), ['booking_matches.*', 'r.title', 'r.reference', 'r.event_date', 'r.status as req_status', 'r.id as rid'], 'page', (int) ($f['page'] ?? 1));
        $info = $this->bookings->artistInfo(collect($page->items())->pluck('artist_id')->unique()->all());

        return $this->ok([
            'items' => collect($page->items())->map(fn ($m) => [
                'requirement_id' => $m->rid, 'title' => $m->title, 'reference' => $m->reference,
                'event_date' => substr((string) $m->event_date, 0, 10), 'requirement_status' => $m->req_status,
                'artist' => $this->engagedArtist($info[$m->artist_id] ?? null, $m),
            ] + $this->bookings->matchState($m))->values(),
            'meta' => $this->meta($page),
            'counts' => $counts,
        ]);
    }

    public function bookings(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $this->bookings->autoComplete();
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['confirmed', 'completed', 'not_performed', 'cancelled', 'all'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $base = $this->matchBase($partner->id)->whereNotNull('booking_matches.booking_status');
        $counts = (clone $base)->select('booking_matches.booking_status', DB::raw('COUNT(*) as c'))->groupBy('booking_matches.booking_status')->pluck('c', 'booking_status');
        $status = $f['status'] ?? 'all';
        $page = (clone $base)->when($status !== 'all', fn ($q) => $q->where('booking_matches.booking_status', $status))
            ->orderByDesc('r.event_date')
            ->paginate($this->perPage($request), ['booking_matches.*', 'r.title', 'r.reference', 'r.event_date', 'r.venue', 'r.city', 'r.id as rid'], 'page', (int) ($f['page'] ?? 1));
        $info = $this->bookings->artistInfo(collect($page->items())->pluck('artist_id')->unique()->all());

        return $this->ok([
            'items' => collect($page->items())->map(fn ($m) => [
                'requirement_id' => $m->rid, 'title' => $m->title, 'reference' => $m->reference,
                'event_date' => substr((string) $m->event_date, 0, 10), 'venue' => collect([$m->venue, $m->city])->filter()->implode(', '),
                'artist' => $this->engagedArtist($info[$m->artist_id] ?? null, $m),
            ] + $this->bookings->matchState($m))->values(),
            'meta' => $this->meta($page),
            'counts' => ['confirmed' => (int) ($counts['confirmed'] ?? 0), 'completed' => (int) ($counts['completed'] ?? 0),
                'not_performed' => (int) ($counts['not_performed'] ?? 0),
                'cancelled' => (int) ($counts['cancelled'] ?? 0), 'all' => (int) $counts->sum()],
        ]);
    }

    /** Mobile engagement report: totals, status split and a 6-month booking trend. */
    public function reports(Request $request): JsonResponse
    {
        $partner = $this->partnerUser($request);
        $reqs = Requirement::query()->where('organisation_id', $partner->id)->where('status', '!=', 'draft');
        $matches = $this->matchBase($partner->id);
        $from = now()->startOfMonth()->subMonths(5);
        $byMonth = (clone $matches)->whereIn('booking_matches.booking_status', ['confirmed', 'completed'])
            ->whereDate('r.event_date', '>=', $from->toDateString())
            ->selectRaw("to_char(r.event_date, 'YYYY-MM') as m, COUNT(*) as c")->groupBy(DB::raw("to_char(r.event_date, 'YYYY-MM')"))->pluck('c', 'm');

        return $this->ok([
            'totals' => [
                'opportunities' => (clone $reqs)->count(),
                'artists_reached' => (clone $matches)->distinct()->count('booking_matches.artist_id'),
                'requests_sent' => (clone $matches)->whereNotNull('booking_matches.invited_at')->count(),
                'accepted' => (clone $matches)->where('booking_matches.interest', 'interested')->count(),
                'declined' => (clone $matches)->where('booking_matches.interest', 'not_available')->count(),
                'bookings' => (clone $matches)->whereIn('booking_matches.booking_status', ['confirmed', 'completed'])->count(),
                'completed' => (clone $matches)->where('booking_matches.booking_status', 'completed')->count(),
                'cancelled' => (clone $matches)->where('booking_matches.booking_status', 'cancelled')->count(),
                'average_rating' => ($a = (clone $matches)->avg('booking_matches.rating')) ? round((float) $a, 1) : null,
            ],
            'by_status' => collect(Requirement::STATUS_LABELS)->except('draft')
                ->map(fn ($label, $key) => ['status' => $key, 'label' => $label, 'count' => (clone $reqs)->where('status', $key)->count()])->values(),
            'by_category' => (clone $reqs)->select('programme_type as name', DB::raw('COUNT(*) as count'))->groupBy('programme_type')->orderByDesc('count')->get(),
            'trend' => collect(range(5, 0))->map(function ($i) use ($byMonth) {
                $m = now()->startOfMonth()->subMonths($i)->format('Y-m');

                return ['month' => $m, 'bookings' => (int) ($byMonth[$m] ?? 0)];
            })->values(),
        ]);
    }

    // ---------------------------------------------------------------------

    private function card(array $a, bool $withContact = false): array
    {
        $out = collect($a)->only(['id', 'name', 'type', 'regno', 'location', 'art_forms', 'photo', 'accredited'])->all();
        $out['type_key'] = array_search($a['role_id'], self::TYPES, true) ?: 'individual';
        if ($withContact) {
            $out['email'] = $a['email'];
            $out['mobile'] = $a['mobile'];
        }

        return $out;
    }

    private function engagedArtist(?array $a, BookingMatch $m): ?array
    {
        if (! $a) {
            return null;
        }
        $card = collect($a)->only(['id', 'name', 'type', 'regno', 'location', 'art_forms', 'photo'])->all();
        if ($m->interest === 'interested' || $m->booking_status !== null) {
            $card += ['email' => $a['email'], 'mobile' => $a['mobile']];
        }

        return $card;
    }

    private function searchOptions(): array
    {
        $o = $this->bookings->options();

        return [
            'art_forms' => $o['art_forms'],
            'sub_art_forms' => $o['sub_art_forms'],
            'states' => $o['states'],
            'districts' => $o['districts'],
            'types' => [
                ['value' => 'individual', 'label' => 'Individual Artists'],
                ['value' => 'group', 'label' => 'Artist Groups'],
                ['value' => 'organisation', 'label' => 'Organisations / Institutes'],
            ],
        ];
    }
}
