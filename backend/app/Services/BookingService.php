<?php

namespace App\Services;

use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Jobs\SendBookingNotifications;
use App\Jobs\SendInviteSms;
use App\Mail\BookingInterestMail;
use App\Mail\BookingMatchMail;
use App\Mail\BookingStatusMail;
use App\Models\BookingMatch;
use App\Models\BookingRequirement as Requirement;
use App\Models\EngagementPartnerProfile;
use App\Models\User;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Opportunities & bookings.
 *
 * Engagement Partners (role 11) post opportunities. A "public" opportunity is
 * matched against artist accounts and every match is emailed; an "invite only"
 * one reaches only the artists the partner sends an engagement request to.
 * Artists reply (interested / accept, or not available / decline); the partner
 * confirms the booking on call or by email and records it, marks it completed,
 * and can leave feedback and upload event photos / videos.
 *
 * Who matches a public opportunity (all must hold):
 *   - Individual Artist (5), Artist Group (6) or Organisation / Institute (7),
 *     as the opportunity asks (or all three);
 *   - account active and registration approved (users.active = 1, verified_status = 1);
 *   - art form: an individual's primary category = the art form (and the specific
 *     art form, when one is asked for); a group / institute lists the art form;
 *   - location: same district / same State / UT / all India (match_scope);
 *   - language, when the opportunity names one.
 *
 * There is no payment of any kind on the platform: "agreed fee" is only a note
 * of what the partner and the artist agreed between themselves.
 */
class BookingService
{
    use ConsoleScope { uploadUrl as public; }

    public const ARTIST_TYPES = [5 => 'Individual Artist', 6 => 'Artist Group', 7 => 'Organisation / Institute'];

    public function __construct(
        private readonly EmailService $email,
        private readonly NotificationService $notifications,
        private readonly SmsService $sms,
    ) {}

    // ------------------------------------------------------------- options

    public function options(): array
    {
        $artForms = DB::table('art_forms')->where('country_id', ArtistProfileService::INDIA)->where('status', 1)
            ->orderBy('sort_order')->orderBy('name')->get(['id', 'parent_id', 'name']);

        return [
            'art_forms'       => $artForms->where('parent_id', 0)->values(),
            'sub_art_forms'   => $artForms->where('parent_id', '>', 0)->values(),
            'states'          => DB::table('states')->orderBy('StateName')->get(['id', 'StateName as name']),
            'districts'       => DB::table('districts as d')->join('states as s', 's.StateCode', '=', 'd.StateCode')
                ->orderBy('d.DistrictName')->get(['d.id', 's.id as state_id', 'd.DistrictName as name']),
            'languages'       => DB::table('art_languages')->where('country_id', ArtistProfileService::INDIA)->where('status', 1)->orderBy('sort_order')->orderBy('name')->get(['id', 'name']),
            'programme_types' => ArtistProfileService::PROGRAMME_TYPES,
            'audience_sizes'  => ArtistProfileService::AUDIENCE_SIZES,
            'artist_types'    => collect(self::ARTIST_TYPES)->map(fn ($l, $v) => ['value' => (string) $v, 'label' => $l])->values(),
            'scopes'          => collect(Requirement::SCOPES)->map(fn ($l, $v) => ['value' => $v, 'label' => $l])->values(),
            'visibility'      => collect(Requirement::VISIBILITY)->map(fn ($l, $v) => ['value' => $v, 'label' => $l])->values(),
        ];
    }

    // ---------------------------------------------------------- validation

    /** $firstPublish: a new / draft opportunity being published (invite only then needs 1–5 selected artists). */
    public function validate(Request $request, bool $publishing, bool $firstPublish = false): array
    {
        $inviteOnly = $request->input('visibility') === 'invite_only';
        $maxPicked = config('portal.booking.max_selected_artists');
        $eligibleArtist = function ($attr, $value, $fail) {
            if (! $this->eligibleArtists()->where('u.id', (int) $value)->exists()) {
                $fail('This artist account is not active or not verified.');
            }
        };
        $topArtForm = Rule::exists('art_forms', 'id')->where('country_id', ArtistProfileService::INDIA)->where('status', 1)->where('parent_id', 0);
        $stateCode = DB::table('states')->where('id', $request->integer('state_id'))->value('StateCode');
        $today = now()->toDateString();
        // Compare with another date field explicitly (field-name parameters make Carbon warn).
        $other = fn (string $field) => strtotime((string) $request->input($field)) ?: null;
        $notBefore = fn (string $field, string $msg) => function ($attr, $value, $fail) use ($other, $field, $msg) {
            $o = $other($field);
            if ($o && strtotime((string) $value) && strtotime((string) $value) < $o) {
                $fail($msg);
            }
        };
        $notAfter = fn (string $field, string $msg) => function ($attr, $value, $fail) use ($other, $field, $msg) {
            $o = $other($field);
            if ($o && strtotime((string) $value) && strtotime((string) $value) > $o) {
                $fail($msg);
            }
        };

        // Older clients sent one art form; treat it as a single artist / group row.
        if (! $request->has('slots') && $request->filled('art_form_id')) {
            $request->merge(['slots' => [[
                'art_form_ids' => [$request->input('art_form_id')], 'artist_type' => $request->input('artist_type'),
                'sub_art_form_id' => $request->input('sub_art_form_id'), 'language_id' => $request->input('language_id'),
                'performers_needed' => $request->input('performers_needed'),
            ]]]);
        }
        // Older clients sent one specialisation per row; treat it as a one-item sub category list.
        $slots = collect((array) $request->input('slots', []))->map(function ($s) {
            if (is_array($s) && ! array_key_exists('sub_art_form_ids', $s) && ! empty($s['sub_art_form_id'])) {
                $s['sub_art_form_ids'] = [$s['sub_art_form_id']];
            }

            return $s;
        })->all();
        $request->merge(['slots' => $slots]);
        // A sub category must belong to one of the art forms selected in that row.
        $subRule = function ($attr, $value, $fail) use ($slots) {
            $i = (int) explode('.', $attr)[1];
            $parents = array_map('intval', (array) ($slots[$i]['art_form_ids'] ?? []));
            $ok = $parents && DB::table('art_forms')->where('id', (int) $value)->where('status', 1)->whereIn('parent_id', $parents)->exists();
            if (! $ok) {
                $fail('Choose sub art forms of the selected art forms.');
            }
        };

        return $request->validate([
            'title'                   => ['required', 'string', 'max:200'],
            'programme_type'          => ['required', Rule::in(ArtistProfileService::PROGRAMME_TYPES)],
            'slots'                   => ['required', 'array', 'min:1', 'max:'.config('portal.booking.max_slots')],
            'slots.*.art_form_ids'    => ['required', 'array', 'min:1', 'max:1'],
            'slots.*.art_form_ids.*'  => ['integer', 'distinct', $topArtForm],
            'slots.*.artist_type'     => ['nullable', Rule::in(array_map('strval', array_keys(self::ARTIST_TYPES)))],
            'slots.*.sub_art_form_ids'   => ['nullable', 'array', 'max:30'],
            'slots.*.sub_art_form_ids.*' => ['integer', 'distinct', $subRule],
            'slots.*.language_id'     => ['nullable', 'integer', Rule::exists('art_languages', 'id')->where('country_id', ArtistProfileService::INDIA)->where('status', 1)],
            'slots.*.performers_needed' => ['nullable', 'integer', 'min:1', 'max:500'],
            'venue_map_url'           => ['nullable', 'string', 'max:500', function ($attr, $value, $fail) {
                if (! self::isGoogleMapsUrl((string) $value)) {
                    $fail('Paste the Google Maps link of the venue (Share → Copy link in Google Maps).');
                }
            }],
            'event_date'              => ['required', 'date', 'after_or_equal:'.$today],
            'event_end_date'          => ['nullable', 'date', $notBefore('event_date', 'The end date cannot be before the event date.')],
            'event_time'              => ['required', 'string', 'max:50'],
            'end_time'                => ['nullable', 'string', 'max:50', function ($attr, $value, $fail) use ($request) {
                $start = (string) $request->input('event_time');
                $hm = '/^\d{2}:\d{2}$/';
                if ($request->filled('event_end_date') && $request->input('event_end_date') === $request->input('event_date')
                    && preg_match($hm, $start) && preg_match($hm, (string) $value) && $value <= $start) {
                    $fail('The event must end after it starts.');
                }
            }],
            'duration'                => ['nullable', 'string', 'max:100'],
            'venue'                   => ['required', 'string', 'max:255'],
            'city'                    => ['required', 'string', 'max:100'],
            'state_id'                => ['required', 'integer', Rule::exists('states', 'id')],
            'district_id'             => ['nullable', 'required_if:match_scope,district', 'integer', Rule::exists('districts', 'id')->where('StateCode', $stateCode ?? -1)],
            'match_scope'             => ['required', Rule::in(array_keys(Requirement::SCOPES))],
            'visibility'              => ['required', Rule::in(array_keys(Requirement::VISIBILITY))],
            'artist_ids'              => array_merge(['nullable', 'array', 'max:'.$maxPicked], $inviteOnly && $firstPublish ? ['required', 'min:1'] : []),
            'artist_ids.*'            => ['integer', 'distinct', $eligibleArtist],
            'audience_size'          => ['nullable', Rule::in(ArtistProfileService::AUDIENCE_SIZES)],
            'budget'                  => ['nullable', 'string', 'max:150'],
            'description'             => ['required', 'string', 'max:5000'],
            'technical_requirements'  => ['nullable', 'string', 'max:3000'],
            'artist_requirements'     => ['nullable', 'string', 'max:3000'],
            'additional_instructions' => ['nullable', 'string', 'max:3000'],
            'respond_by'              => ['nullable', 'date', 'after_or_equal:'.$today, $notAfter('event_date', 'The last date to respond must be on or before the event date.')],
            'contact_name'            => ['required', 'string', 'max:150'],
            'contact_mobile'          => ['required', 'regex:/^[6-9]\d{9}$/'],
            'contact_email'           => ['required', 'email:rfc', 'max:191'],
        ], [
            'event_date.after_or_equal'  => 'The event start date cannot be in the past.',
            'slots.required'             => 'Add at least one artist / group requirement.',
            'slots.max'                  => 'You can add up to '.config('portal.booking.max_slots').' artist / group requirements.',
            'slots.*.art_form_ids.required' => 'Select the art form.',
            'slots.*.art_form_ids.min'   => 'Select the art form.',
            'slots.*.art_form_ids.max'   => 'Select one art form per artist / group; use "+ Add Artist / Group" for more.',
            'slots.*.art_form_ids.*.distinct' => 'Each art form can be selected once.',
            'slots.*.art_form_ids.*.exists' => 'Select a valid art form.',
            'slots.*.sub_art_form_ids.*.distinct' => 'Each sub art form can be selected once.',
            'slots.*.performers_needed.min' => 'Enter at least 1.',
            'district_id.required_if'    => 'Select the district to match artists from the same district.',
            'district_id.exists'         => 'Select a district of the selected State / UT.',
            'contact_mobile.regex'       => 'Enter a valid 10-digit Indian mobile number.',
            'artist_ids.required'        => 'Select at least one artist to send this invite-only opportunity to.',
            'artist_ids.min'             => 'Select at least one artist to send this invite-only opportunity to.',
            'artist_ids.max'             => "You can select up to {$maxPicked} artists.",
            'artist_ids.*.distinct'      => 'Each artist can be selected once.',
        ], [
            'slots.*.art_form_ids' => 'art forms', 'slots.*.sub_art_form_ids' => 'sub art forms', 'slots.*.artist_type' => 'artist type',
            'slots.*.language_id' => 'language', 'slots.*.performers_needed' => 'number of artists', 'state_id' => 'State / UT',
            'district_id' => 'district', 'respond_by' => 'last date to respond', 'match_scope' => 'artist location',
            'programme_type' => 'event category', 'event_date' => 'event start date', 'event_time' => 'start time', 'end_time' => 'end time',
            'budget' => 'honorarium', 'description' => 'about the event', 'artist_requirements' => 'specific instructions',
            'venue_map_url' => 'venue Google location',
        ]);
    }

    /** Google Maps share / place links (maps.app.goo.gl, goo.gl/maps, google.*\/maps, maps.google.*). */
    public static function isGoogleMapsUrl(string $url): bool
    {
        $p = parse_url(trim($url));
        if (! $p || ! in_array(strtolower($p['scheme'] ?? ''), ['http', 'https'], true)) {
            return false;
        }
        $host = strtolower($p['host'] ?? '');
        $path = strtolower($p['path'] ?? '');

        return $host === 'maps.app.goo.gl'
            || ($host === 'goo.gl' && str_starts_with($path, '/maps'))
            || preg_match('/^(www\.)?google\.[a-z.]{2,6}$/', $host) && str_starts_with($path, '/maps')
            || preg_match('/^maps\.google\.[a-z.]{2,6}$/', $host) === 1;
    }

    /**
     * Normalised artist / group rows: from the validated form (slots[]), from a
     * saved opportunity, or from the old single-art-form columns.
     *
     * sub_art_form_ids keeps only sub categories of the row's art forms;
     * sub_art_form_id is the first of them (older screens and columns).
     *
     * @return array<int, array{art_form_ids:int[], sub_art_form_ids:int[], artist_type:?int, sub_art_form_id:?int, language_id:?int, performers_needed:?int}>
     */
    public function slotsOf(array|Requirement $source): array
    {
        $cols = ['art_form_ids', 'sub_art_form_ids', 'artist_type', 'sub_art_form_id', 'language_id', 'performers_needed'];
        if ($source instanceof Requirement) {
            $rows = $source->slots()->get()->map->only($cols)->all();
            $source = $rows ? ['slots' => $rows] : $source->only(['art_form_id', 'artist_type', 'sub_art_form_id', 'language_id', 'performers_needed']);
        }
        $rows = $source['slots'] ?? (! empty($source['art_form_id']) ? [[
            'art_form_ids' => [$source['art_form_id']], 'artist_type' => $source['artist_type'] ?? null,
            'sub_art_form_id' => $source['sub_art_form_id'] ?? null, 'language_id' => $source['language_id'] ?? null,
            'performers_needed' => $source['performers_needed'] ?? null,
        ]] : []);
        $int = fn ($v) => ($v === null || $v === '' || (int) $v === 0) ? null : (int) $v;
        $ids = fn ($v) => array_values(array_unique(array_filter(array_map('intval', (array) $v))));

        $subsIn = collect($rows)->flatMap(fn ($s) => $ids(($s['sub_art_form_ids'] ?? null) ?: ($s['sub_art_form_id'] ?? [])));
        $parents = $this->subParents($subsIn->unique()->values()->all());

        $vocal = $this->vocalSubIds();

        return collect($rows)->map(function ($s) use ($int, $ids, $parents, $vocal) {
            $afs = $ids($s['art_form_ids'] ?? []);
            $subs = array_values(array_filter(
                $ids(($s['sub_art_form_ids'] ?? null) ?: ($s['sub_art_form_id'] ?? [])),
                fn ($id) => in_array($parents[$id] ?? 0, $afs, true),
            ));

            return [
                'art_form_ids' => $afs, 'sub_art_form_ids' => $subs, 'artist_type' => $int($s['artist_type'] ?? null),
                'sub_art_form_id' => $subs[0] ?? null,
                // Performance language is asked only for vocal sub categories (Hindustani / Carnatic Vocal).
                'language_id' => array_intersect($subs, $vocal) ? $int($s['language_id'] ?? null) : null,
                'performers_needed' => $int($s['performers_needed'] ?? null),
            ];
        })->filter(fn ($s) => $s['art_form_ids'])->values()->all();
    }

    /** Sub categories that ask for a performance language (matched by name, see VOCAL_SUB_ART_FORMS). */
    public const VOCAL_SUB_ART_FORMS = ['hindustani vocal', 'carnatic vocal'];

    /** @return int[] */
    private function vocalSubIds(): array
    {
        return $this->vocalSubIds ??= DB::table('art_forms')->where('parent_id', '>', 0)
            ->whereIn(DB::raw('LOWER(TRIM(name))'), self::VOCAL_SUB_ART_FORMS)->pluck('id')->map(fn ($id) => (int) $id)->all();
    }

    private ?array $vocalSubIds = null;

    /** @return array<int, int> sub category id => parent art form id */
    private function subParents(array $ids): array
    {
        return $ids ? DB::table('art_forms')->whereIn('id', $ids)->where('parent_id', '>', 0)->pluck('parent_id', 'id')->map(fn ($p) => (int) $p)->all() : [];
    }

    // ------------------------------------------------------------ matching

    /** Artist accounts that may receive opportunities (approved and active). */
    public function eligibleArtists(): Builder
    {
        return DB::table('users as u')->whereIn('u.role_id', array_keys(self::ARTIST_TYPES))
            ->where('u.active', 1)->where('u.verified_status', 1)
            ->where(fn ($q) => \App\Support\AccountStatus::visible($q, 'u'));
    }

    /**
     * Users who fit the criteria: location (match_scope, state_id, district_id)
     * plus ANY of the artist / group rows (slots, see slotsOf()). Within a row
     * the artist must fit the type, ANY of its art forms and the language.
     */
    public function matchQuery(array $c): Builder
    {
        $slots = $this->slotsOf($c);
        $csvHas = fn (string $col, int $id) => ["(',' || REPLACE(COALESCE({$col}, ''), ' ', '') || ',') LIKE ?", ["%,{$id},%"]];

        $q = $this->eligibleArtists()
            ->leftJoin('artist_registrations as ar', 'ar.user_id', '=', 'u.id')
            ->leftJoin('artist_group_details as ag', 'ag.user_id', '=', 'u.id')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'u.id');

        if (! $slots) {
            return $q->whereRaw('1 = 0');
        }

        $q->where(function ($any) use ($slots, $csvHas) {
            foreach ($slots as $s) {
                $any->orWhere(function ($row) use ($s, $csvHas) {
                    $afs = $s['art_form_ids'];
                    $parents = $this->subParents($s['sub_art_form_ids']);
                    $lang = (int) ($s['language_id'] ?? 0);
                    $row->whereIn('u.role_id', $s['artist_type'] ? [(int) $s['artist_type']] : array_keys(self::ARTIST_TYPES));
                    $row->where(function ($w) use ($afs, $parents, $csvHas) {
                        // Individual artists: an art form with chosen sub categories needs one of them;
                        // groups / institutes record only main art forms, so sub categories do not narrow them.
                        $w->where(function ($i) use ($afs, $parents) {
                            $i->where('u.role_id', 5)->where(function ($x) use ($afs, $parents) {
                                foreach ($afs as $af) {
                                    $subs = array_keys(array_filter($parents, fn ($p) => $p === $af));
                                    $x->orWhere(fn ($y) => $subs
                                        ? $y->where('ar.art_form_id', $af)->where(function ($z) use ($subs, $csvHas) {
                                            foreach ($subs as $sub) { // any of the artist's sub art forms
                                                [$sql, $b] = $csvHas('ar.subgenre_ids', (int) $sub);
                                                $z->orWhereRaw($sql, $b);
                                            }
                                        })
                                        : $y->where('ar.art_form_id', $af));
                                }
                            });
                        })->orWhere(function ($g) use ($afs, $csvHas) {
                            $g->where('u.role_id', 6)->where(function ($x) use ($afs, $csvHas) {
                                $x->whereIn('ag.primary_art_form_id', $afs);
                                foreach ($afs as $af) {
                                    [$sql, $b] = $csvHas('ag.art_form_id', $af);
                                    $x->orWhereRaw($sql, $b);
                                }
                            });
                        })->orWhere(function ($o) use ($afs, $csvHas) {
                            $o->where('u.role_id', 7)->where(function ($x) use ($afs, $csvHas) {
                                foreach ($afs as $af) {
                                    [$sql, $b] = $csvHas('ai.art_form_id', $af);
                                    $x->orWhereRaw($sql, $b);
                                }
                            });
                        });
                    });
                    if ($lang) {
                        [$s1, $b1] = $csvHas('ar.language_id', $lang);
                        [$s2, $b2] = $csvHas('ag.language_id', $lang);
                        [$s3, $b3] = $csvHas('ai.language_id', $lang);
                        // Individuals: performance languages (older profiles) or spoken languages.
                        [$s4, $b4] = $csvHas('ar.spoken_language_id', $lang);
                        $row->where(fn ($w) => $w->whereRaw($s1, $b1)->orWhereRaw($s2, $b2)->orWhereRaw($s3, $b3)->orWhereRaw($s4, $b4));
                    }
                });
            }
        });

        match ($c['match_scope'] ?? 'state') {
            'district' => $q->where('u.district', (int) ($c['district_id'] ?? 0)),
            'india'    => null,
            default    => $q->where('u.state', (int) ($c['state_id'] ?? 0)),
        };

        return $q;
    }

    public function matchCount(array $criteria): int
    {
        return $this->matchQuery($criteria)->distinct()->count('u.id');
    }

    /**
     * Public opportunities: adds artists who match now and are not yet linked,
     * then emails them after the response. Artists matched earlier stay linked.
     */
    public function syncMatches(Requirement $r): int
    {
        if ($r->visibility === 'invite_only') {
            return 0;
        }
        $ids = $this->matchQuery(['slots' => $this->slotsOf($r)] + $r->only(['match_scope', 'state_id', 'district_id']))
            ->distinct()->pluck('u.id');
        $already = DB::table('booking_matches')->where('requirement_id', $r->id)->pluck('artist_id')->flip();
        $new = $ids->reject(fn ($id) => isset($already[$id]))->values();
        $now = now();
        $added = 0;
        foreach ($new->chunk(500) as $chunk) {
            $added += DB::table('booking_matches')->insertOrIgnore($chunk->map(fn ($id) => [
                'requirement_id' => $r->id, 'artist_id' => $id, 'source' => 'matched', 'email_status' => 'pending', 'interest' => 'pending',
                'created_at' => $now, 'updated_at' => $now,
            ])->values()->all());
        }
        if ($added) {
            $this->notifications->notify($new->all(), 'New opportunity: '.$r->title,
                $this->organisationName($r->organisation_id).' is looking for artists like you. Event on '.$this->dateRange($r).'.',
                '/opportunities/view?id='.$r->id);
            DB::afterCommit(fn () => SendBookingNotifications::dispatch($r->id)->afterResponse());
        }

        return $added;
    }

    /** Emails every matched / invited artist not yet told about a live opportunity. */
    public function notifyPending(int $requirementId): array
    {
        $r = Requirement::query()->find($requirementId);
        if (! $r || ! $r->isLive()) {
            return ['sent' => 0, 'failed' => 0];
        }
        $details = $this->mailDetails($r);
        $url = \App\Support\ConsoleUrl::to('/opportunities/view?id='.$r->id);
        $sent = $failed = 0;

        BookingMatch::query()->where('requirement_id', $r->id)->where('email_status', 'pending')->with('artist:id,full_name,email,role_id')
            ->chunkById(100, function ($matches) use ($details, $url, &$sent, &$failed) {
                foreach ($matches as $m) {
                    // Claim the row first so overlapping runs never email twice.
                    if (BookingMatch::query()->whereKey($m->id)->where('email_status', 'pending')->update(['email_status' => 'sending', 'updated_at' => now()]) !== 1) {
                        continue;
                    }
                    $ok = $m->artist?->email && $this->email->send($m->artist->email, BookingMatchMail::class, [
                        $this->artistNames([$m->artist_id])[$m->artist_id] ?? $m->artist->full_name, $details, $url,
                        $m->isInvited(), $m->invite_message,
                    ], (bool) config('mail_notifications.booking_match', true));
                    $m->update(['email_status' => $ok ? 'sent' : 'failed', 'notified_at' => $ok ? now() : null, 'email_error' => $ok ? null : 'Email could not be sent.']);
                    $ok ? $sent++ : $failed++;
                }
            });

        return ['sent' => $sent, 'failed' => $failed];
    }

    // ------------------------------------------------------------- actions

    /** Create or update an opportunity; publish = open it and notify matching artists. */
    public function save(User $partner, ?Requirement $r, array $data, bool $publish): Requirement
    {
        return DB::transaction(function () use ($partner, $r, $data, $publish) {
            $slots = $this->slotsOf($data);
            $picked = ($data['visibility'] ?? 'public') === 'invite_only'
                ? array_values(array_unique(array_map('intval', (array) ($data['artist_ids'] ?? [])))) : [];
            unset($data['slots'], $data['artist_ids']);
            $data['selected_artist_ids'] = $picked ? implode(',', $picked) : null;
            // The single-art-form columns mirror the first row (lists, reports, older screens);
            // the number of artists is the total over all rows.
            $first = $slots[0];
            $counts = array_filter(array_column($slots, 'performers_needed'));
            $data = array_merge($data, [
                'art_form_id' => $first['art_form_ids'][0], 'sub_art_form_id' => $first['sub_art_form_id'],
                'artist_type' => count(array_unique(array_column($slots, 'artist_type'))) === 1 ? $first['artist_type'] : null,
                'language_id' => $first['language_id'],
                'performers_needed' => $counts ? array_sum($counts) : null,
                'venue_map_url' => trim((string) ($data['venue_map_url'] ?? '')) ?: null,
            ]);
            if ($data['match_scope'] !== 'district' && empty($data['district_id'])) {
                $data['district_id'] = null;
            }
            if (! $r) {
                $r = Requirement::query()->create($data + ['organisation_id' => $partner->id, 'reference' => 'TMP-'.Str::random(20), 'status' => Requirement::STATUS_DRAFT]);
                $r->update(['reference' => sprintf('OP-%s-%05d', now()->format('Y'), $r->id)]);
            } else {
                $r->update($data);
            }
            \App\Models\BookingRequirementSlot::query()->where('requirement_id', $r->id)->delete();
            foreach ($slots as $i => $s) {
                $r->slots()->create($s + ['position' => $i]);
            }
            if ($publish && $r->status === Requirement::STATUS_DRAFT) {
                $r->update(['status' => Requirement::STATUS_OPEN, 'published_at' => now()]);
            }
            if (in_array($r->status, [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED], true)) {
                $this->syncMatches($r);
            }
            // Invite only: the artists picked in the form get the engagement request (email + SMS)
            // once it is live; artists already invited are not asked again.
            if ($picked && $r->isLive()) {
                $already = BookingMatch::query()->where('requirement_id', $r->id)->whereIn('artist_id', $picked)
                    ->whereNotNull('invited_at')->pluck('artist_id')->all();
                $new = array_values(array_diff($picked, array_map('intval', $already)));
                if ($new) {
                    $this->invite($r, $new, null);
                }
            }

            return $r->fresh();
        });
    }

    /**
     * Engagement requests: the partner invites chosen artists to a published,
     * live opportunity. Already-linked artists are re-invited (their earlier
     * response is cleared unless they are booked); everyone invited gets an
     * email and an in-app notification.
     *
     * @return array{invited:int, skipped:array<int,string>}
     */
    public function invite(Requirement $r, array $artistIds, ?string $message): array
    {
        if (! $r->isLive()) {
            throw ValidationException::withMessages(['requirement_id' => 'Engagement requests can be sent only for a published opportunity of a future event.']);
        }
        $eligible = $this->eligibleArtists()->whereIn('u.id', $artistIds)->pluck('u.id')->flip();
        $skipped = [];
        $invited = [];

        DB::transaction(function () use ($r, $artistIds, $message, $eligible, &$skipped, &$invited) {
            $now = now();
            foreach (array_unique(array_map('intval', $artistIds)) as $id) {
                if (! isset($eligible[$id])) {
                    $skipped[$id] = 'This artist account is not active or not verified.';
                    continue;
                }
                $m = BookingMatch::query()->where('requirement_id', $r->id)->where('artist_id', $id)->lockForUpdate()->first();
                if ($m && in_array($m->booking_status, ['confirmed', 'completed'], true)) {
                    $skipped[$id] = 'This artist is already booked for this opportunity.';
                    continue;
                }
                $values = [
                    'invited_at' => $now, 'invite_message' => $message, 'interest' => 'pending', 'interest_note' => null,
                    'responded_at' => null, 'booking_status' => null, 'email_status' => 'pending', 'email_error' => null,
                ];
                $m ? $m->update($values) : BookingMatch::query()->create($values + ['requirement_id' => $r->id, 'artist_id' => $id, 'source' => 'invited']);
                $invited[] = $id;
            }
            if ($invited) {
                $this->notifications->notify($invited, 'Engagement request: '.$r->title,
                    $this->organisationName($r->organisation_id).' has invited you to perform on '.$this->dateRange($r).'. Please accept or decline.',
                    '/opportunities/view?id='.$r->id);
                DB::afterCommit(fn () => SendBookingNotifications::dispatch($r->id)->afterResponse());
                DB::afterCommit(fn () => SendInviteSms::dispatch($r->id, $invited)->afterResponse());
            }
        });

        return ['invited' => count($invited), 'skipped' => $skipped];
    }

    /** SMS to artists sent an engagement request (MOBILE_SMS_ENABLED / SMS_DRIVER in .env). */
    public function smsInvited(int $requirementId, array $artistIds): int
    {
        $r = Requirement::query()->find($requirementId);
        if (! $r || ! $r->isLive() || ! $artistIds || ! SmsService::enabled()) {
            return 0;
        }
        $link = \App\Support\ConsoleUrl::to('/opportunities/view?id='.$r->id);
        $values = ['Organiser' => $this->organisationName($r->organisation_id), 'Event Name' => Str::limit($r->title, 60), 'Date' => $this->dateRange($r), 'View Link' => $link];
        // Administration -> Email & SMS Templates (opportunity_invitation); built-in text when it is missing.
        $templates = app(MessageTemplateService::class);
        $template = $templates->active('sms', 'opportunity_invitation');
        if (! $template && $templates->isSwitchedOff('sms', 'opportunity_invitation')) {
            return 0;
        }
        $text = sprintf('%s has sent you an engagement request for "%s" on %s. Please accept or decline: %s - '.config('portal.name').', '.config('portal.ministry'),
            $values['Organiser'], $values['Event Name'], $values['Date'], $link);
        $sent = 0;
        foreach (DB::table('users')->whereIn('id', $artistIds)->pluck('mobile') as $mobile) {
            $mobile = preg_replace('/\D/', '', (string) $mobile);
            if (strlen($mobile) < 10) {
                continue;
            }
            $ok = $template
                ? $templates->sendSms(substr($mobile, -10), 'opportunity_invitation', $values, $template)
                : $this->sms->send(substr($mobile, -10), $text);
            if ($ok) {
                $sent++;
            }
        }

        return $sent;
    }

    /** close | cancel | reopen, by the partner or an Admin. */
    public function changeStatus(Requirement $r, string $action, ?string $reason, User $actor): Requirement
    {
        $live = [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED];
        return DB::transaction(function () use ($r, $action, $reason, $actor, $live) {
            $r = Requirement::query()->lockForUpdate()->findOrFail($r->id);
            if ($action === 'reopen') {
                if ($r->status !== Requirement::STATUS_CLOSED || $r->event_date->endOfDay()->isPast()) {
                    throw ValidationException::withMessages(['action' => 'Only a closed opportunity for a future event can be reopened.']);
                }
                $booked = $r->matches()->where('booking_status', 'confirmed')->exists();
                $r->update(['status' => $booked ? Requirement::STATUS_BOOKED : Requirement::STATUS_OPEN, 'closed_at' => null, 'close_reason' => null, 'closed_by' => null]);

                return $r;
            }
            if (! in_array($r->status, $live, true) && ! ($action === 'cancel' && $r->status === Requirement::STATUS_CLOSED)) {
                throw ValidationException::withMessages(['action' => 'This opportunity is not open.']);
            }
            $r->update([
                'status' => $action === 'cancel' ? Requirement::STATUS_CANCELLED : Requirement::STATUS_CLOSED,
                'closed_at' => now(), 'close_reason' => $reason, 'closed_by' => $actor->id,
            ]);
            if ($action === 'cancel') {
                // Confirmed bookings fall with the event; tell those artists.
                $booked = $r->matches()->where('booking_status', 'confirmed')->get();
                foreach ($booked as $m) {
                    $m->update(['booking_status' => 'cancelled', 'booking_remarks' => 'Event cancelled'.($reason ? ': '.$reason : '.')]);
                    $this->notifications->notify($m->artist_id, 'Booking cancelled: '.$r->title, 'The event has been cancelled.', '/engagement-history');
                    DB::afterCommit(fn () => $this->notifyBooking($m->fresh(), 'cancelled'));
                }
            }

            return $r;
        });
    }

    public function respond(BookingMatch $m, string $interest, ?string $note): BookingMatch
    {
        $r = $m->requirement;
        if (! $r->isLive() || $m->booking_status === 'confirmed' || $m->booking_status === 'completed') {
            throw ValidationException::withMessages(['interest' => 'This opportunity is no longer open for responses.']);
        }
        $changed = $m->interest !== $interest;
        $m->update(['interest' => $interest, 'interest_note' => $note, 'responded_at' => now()]);
        if ($changed) {
            $m = $m->fresh();
            $name = $this->artistNames([$m->artist_id])[$m->artist_id] ?? 'An artist';
            $this->notifications->notify($r->organisation_id, $name.' – '.$m->interestLabel().': '.$r->title, $note, '/requirements/view?id='.$r->id);
            $this->notifyInterest($m);
        }

        return $m;
    }

    /** Partner records a booking confirmed on call / email. */
    public function confirm(BookingMatch $m, array $data, User $actor): BookingMatch
    {
        return DB::transaction(function () use ($m, $data, $actor) {
            $r = Requirement::query()->lockForUpdate()->findOrFail($m->requirement_id);
            if (! $r->isLive()) {
                throw ValidationException::withMessages(['booking' => 'Bookings can be recorded only for an open opportunity of a future event.']);
            }
            if ($m->booking_status === 'confirmed') {
                throw ValidationException::withMessages(['booking' => 'This artist is already booked.']);
            }
            if ($m->interest !== 'interested') {
                throw ValidationException::withMessages(['booking' => $m->interest === 'not_available'
                    ? 'This artist has said they are not available. Send a new engagement request first.'
                    : 'A booking can be recorded once the artist has accepted the request / said they are interested.']);
            }
            $m->update([
                'booking_status' => 'confirmed', 'confirmed_via' => $data['confirmed_via'], 'confirmed_on' => $data['confirmed_on'],
                'agreed_fee' => $data['agreed_fee'] ?? null, 'booking_remarks' => $data['remarks'] ?? null,
                'booked_by' => $actor->id, 'booked_at' => now(),
            ]);
            if ($r->status === Requirement::STATUS_OPEN) {
                $r->update(['status' => Requirement::STATUS_BOOKED]);
            }
            $this->notifications->notify($m->artist_id, 'Booking confirmed: '.$r->title,
                'Your performance on '.$this->dateRange($r).' at '.$r->venue.' is confirmed.', '/performances');
            DB::afterCommit(fn () => $this->notifyBooking($m->fresh(), 'confirmed'));

            return $m;
        });
    }

    /** completed | cancelled for a confirmed booking. */
    public function updateBooking(BookingMatch $m, string $status, ?string $remarks): BookingMatch
    {
        return DB::transaction(function () use ($m, $status, $remarks) {
            if ($m->booking_status !== 'confirmed') {
                throw ValidationException::withMessages(['status' => 'Only a confirmed booking can be updated.']);
            }
            $m->update(['booking_status' => $status, 'booking_remarks' => $remarks ?: $m->booking_remarks]);
            $r = Requirement::query()->lockForUpdate()->findOrFail($m->requirement_id);
            if ($status === 'cancelled') {
                if ($r->status === Requirement::STATUS_BOOKED && ! $r->matches()->whereIn('booking_status', ['confirmed', 'completed'])->exists()) {
                    $r->update(['status' => Requirement::STATUS_OPEN]);
                }
                $this->notifications->notify($m->artist_id, 'Booking cancelled: '.$r->title, $remarks, '/engagement-history');
                DB::afterCommit(fn () => $this->notifyBooking($m->fresh(), 'cancelled'));
            } else {
                $this->notifications->notify($m->artist_id, 'Performance completed: '.$r->title, 'The organiser marked your performance as completed.', '/engagement-history');
            }

            return $m;
        });
    }

    // ------------------------------------------- feedback after the event

    /** Last day of the event (Y-m-d). */
    public static function lastDay(Requirement $r): ?string
    {
        return optional($r->event_end_date ?? $r->event_date)->toDateString();
    }

    /** The event is over: its last day has passed, or it is today and the end time has passed. */
    public static function eventOver(Requirement $r): bool
    {
        $last = self::lastDay($r);
        $today = now()->toDateString();
        if (! $last || $last > $today) {
            return false;
        }
        if ($last < $today) {
            return true;
        }
        $end = (string) $r->end_time;

        return preg_match('/^\d{2}:\d{2}/', $end) === 1 && now()->format('H:i') >= substr($end, 0, 5);
    }

    /** Last day to answer; a booking still confirmed after it is completed automatically. */
    public static function feedbackDue(Requirement $r): ?string
    {
        $last = self::lastDay($r);

        return $last ? \Illuminate\Support\Carbon::parse($last)->addDays(config('portal.booking.feedback_days'))->toDateString() : null;
    }

    /** Feedback can be given once the event is over, on a booking that was confirmed. */
    public static function feedbackOpen(BookingMatch $m, Requirement $r): bool
    {
        return in_array($m->booking_status, ['confirmed', 'completed', 'not_performed'], true) && self::eventOver($r);
    }

    /**
     * Who may still change "performed": while the booking is confirmed anyone; after the
     * artist answered, the partner may correct it. A partner or automatic decision is final.
     */
    private function settle(BookingMatch $m, bool $performed, string $by): array
    {
        $open = $m->booking_status === 'confirmed' || ($by === 'partner' && $m->completed_by === 'artist');

        return $open ? [
            'booking_status' => $performed ? 'completed' : 'not_performed', 'completed_by' => $by, 'completed_at' => now(),
        ] : [];
    }

    /** { performed: bool, rating: 1-5 (when performed), feedback (required when not performed) } */
    public function validateFeedback(Request $request, string $whom): array
    {
        $d = $request->validate([
            'performed' => ['required', 'boolean'],
            'rating'    => ['nullable', 'integer', 'between:1,5', 'required_if_accepted:performed'],
            'feedback'  => ['nullable', 'string', 'max:2000', 'required_if_declined:performed'],
        ], [
            'performed.required'            => 'Please answer whether the performance took place on the event date.',
            'rating.required_if_accepted'   => "Please rate {$whom}.",
            'feedback.required_if_declined' => 'Please tell us briefly what happened.',
        ]);

        return [
            'performed' => (bool) $d['performed'],
            'rating' => isset($d['rating']) ? (int) $d['rating'] : null,
            'feedback' => trim((string) ($d['feedback'] ?? '')) ?: null,
        ];
    }

    /** Partner: "Did the artist perform on that date?" + rating of the artist. */
    public function feedback(BookingMatch $m, bool $performed, ?int $rating, ?string $feedback): BookingMatch
    {
        $r = $m->requirement;
        if (! self::feedbackOpen($m, $r)) {
            throw ValidationException::withMessages(['performed' => 'Feedback opens after the event, for a confirmed booking.']);
        }

        return DB::transaction(function () use ($m, $r, $performed, $rating, $feedback) {
            // A final answer (partner / automatic) cannot be changed; only the rating and remarks.
            $settle = $this->settle($m, $performed, 'partner');
            if (! $settle) {
                $performed = $m->booking_status === 'completed';
            }
            $m->update([
                'partner_performed' => $performed, 'rating' => $performed ? $rating : null, 'feedback' => $feedback, 'feedback_at' => now(),
            ] + $settle);
            $this->notifications->notify($m->artist_id, 'Feedback on your performance: '.$r->title,
                $m->booking_status === 'not_performed'
                    ? 'The organiser reported that the performance did not take place.'
                    : 'The organiser confirmed your performance'.($m->rating ? ' and rated it '.$m->rating.'/5' : '').'.',
                '/engagement-history');

            return $m;
        });
    }

    /** Artist: "Did you perform on that date?" + rating of the organiser. */
    public function artistFeedback(BookingMatch $m, bool $performed, ?int $rating, ?string $feedback): BookingMatch
    {
        $r = $m->requirement;
        if (! self::feedbackOpen($m, $r)) {
            throw ValidationException::withMessages(['performed' => 'Feedback opens after the event, for a confirmed booking.']);
        }

        return DB::transaction(function () use ($m, $r, $performed, $rating, $feedback) {
            // A final answer (partner / automatic) cannot be changed; only the rating and remarks.
            // Once final, the artist's answer is kept as their own statement only (it no longer changes the status).
            $settle = $this->settle($m, $performed, 'artist');
            $m->update([
                'artist_performed' => $performed, 'artist_rating' => $performed ? $rating : null, 'artist_feedback' => $feedback, 'artist_feedback_at' => now(),
            ] + $settle);
            $name = $this->artistNames([$m->artist_id])[$m->artist_id] ?? 'The artist';
            $this->notifications->notify($r->organisation_id, 'Artist feedback: '.$r->title,
                $name.($performed ? ' confirmed the performance'.($m->artist_rating ? ' and rated the event '.$m->artist_rating.'/5' : '') : ' reported that the performance did not take place').'.',
                '/requirements/view?id='.$r->id);

            return $m;
        });
    }

    /**
     * Bookings still "confirmed" more than FEEDBACK_DAYS after the event (neither side
     * answered) become completed. Runs from the scheduler and, at most every 10 minutes,
     * when booking pages load (the scheduler may not run on every server).
     */
    public function autoComplete(bool $force = false): int
    {
        if (! $force && ! \Illuminate\Support\Facades\Cache::add('bookings:auto-complete', 1, 600)) {
            return 0;
        }
        $cutoff = now()->subDays(config('portal.booking.feedback_days'))->toDateString();
        $due = BookingMatch::query()->where('booking_status', 'confirmed')
            ->whereIn('requirement_id', Requirement::query()->whereRaw('COALESCE(event_end_date, event_date) < ?', [$cutoff])->select('id'))
            ->with('requirement:id,title,organisation_id')->limit(500)->get();
        foreach ($due as $m) {
            $ok = BookingMatch::query()->whereKey($m->id)->where('booking_status', 'confirmed')
                ->update(['booking_status' => 'completed', 'completed_by' => 'auto', 'completed_at' => now(), 'updated_at' => now()]);
            if ($ok && $m->requirement) {
                $this->notifications->notify($m->artist_id, 'Performance completed: '.$m->requirement->title,
                    'No feedback was given within '.config('portal.booking.feedback_days').' days of the event, so the performance was marked completed.', '/engagement-history');
            }
        }

        return $due->count();
    }

    // ------------------------------------------------------- presentation

    /** Opportunity as JSON (names resolved). */
    public function present(Requirement $r): array
    {
        $stats = DB::table('booking_matches')->where('requirement_id', $r->id)
            ->selectRaw("COUNT(*) as matched")
            ->selectRaw("SUM(CASE WHEN email_status = 'sent' THEN 1 ELSE 0 END) as notified")
            ->selectRaw("SUM(CASE WHEN invited_at IS NOT NULL THEN 1 ELSE 0 END) as invited")
            ->selectRaw("SUM(CASE WHEN interest = 'interested' THEN 1 ELSE 0 END) as interested")
            ->selectRaw("SUM(CASE WHEN interest = 'not_available' THEN 1 ELSE 0 END) as declined")
            ->selectRaw("SUM(CASE WHEN booking_status IN ('confirmed', 'completed') THEN 1 ELSE 0 END) as booked")
            ->first();
        $partner = $this->partnerInfo($r->organisation_id);
        $slots = $this->presentSlots($r);

        return [
            'id' => $r->id, 'reference' => $r->reference, 'title' => $r->title, 'programme_type' => $r->programme_type,
            'status' => $r->status, 'status_label' => Requirement::STATUS_LABELS[$r->status] ?? $r->status,
            'live' => $r->isLive(),
            'organisation' => $partner['name'], 'organisation_type' => $partner['type'], 'organisation_verified' => $partner['verified'],
            'art_form_id' => $r->art_form_id, 'sub_art_form_id' => $r->sub_art_form_id,
            // Every art form asked for, over all artist / group rows.
            'art_form' => collect($slots)->pluck('art_forms')->flatten()->unique()->implode(', ') ?: $this->name('art_forms', 'name', $r->art_form_id),
            'sub_art_form' => count($slots) === 1 ? (implode(', ', $slots[0]['sub_art_forms']) ?: null) : ($slots ? null : $this->name('art_forms', 'name', $r->sub_art_form_id)),
            'slots' => $slots,
            'venue_map_url' => $r->venue_map_url,
            'artist_type' => $r->artist_type, 'artist_type_label' => self::ARTIST_TYPES[$r->artist_type] ?? 'Any artist / group / institute',
            'language_id' => $r->language_id, 'language' => $this->name('art_languages', 'name', $r->language_id),
            'performers_needed' => $r->performers_needed,
            'event_date' => optional($r->event_date)->toDateString(), 'event_end_date' => optional($r->event_end_date)->toDateString(),
            'event_time' => $r->event_time, 'end_time' => $r->end_time, 'duration' => $r->duration, 'venue' => $r->venue, 'city' => $r->city,
            'state_id' => $r->state_id, 'district_id' => $r->district_id,
            'state' => $this->name('states', 'StateName', $r->state_id), 'district' => $this->name('districts', 'DistrictName', $r->district_id),
            'match_scope' => $r->match_scope, 'match_scope_label' => Requirement::SCOPES[$r->match_scope] ?? $r->match_scope,
            'visibility' => $r->visibility ?: 'public', 'visibility_label' => Requirement::VISIBILITY[$r->visibility ?: 'public'] ?? null,
            'selected_artists' => collect($this->artistInfo($r->selectedArtistIds()))->map(fn ($a) => ['id' => $a['id'], 'name' => $a['name']])->values()->all(),
            'audience_size' => $r->audience_size, 'budget' => $r->budget, 'description' => $r->description,
            'technical_requirements' => $r->technical_requirements, 'artist_requirements' => $r->artist_requirements,
            'additional_instructions' => $r->additional_instructions, 'respond_by' => optional($r->respond_by)->toDateString(),
            'contact_name' => $r->contact_name, 'contact_mobile' => $r->contact_mobile, 'contact_email' => $r->contact_email,
            // OTP-verified for the saved value (a verified draft publishes without a new OTP).
            'contact_email_verified' => (bool) $r->contact_email_verified_at, 'contact_mobile_verified' => (bool) $r->contact_mobile_verified_at,
            'published_at' => optional($r->published_at)->toIso8601String(), 'closed_at' => optional($r->closed_at)->toIso8601String(),
            'close_reason' => $r->close_reason, 'created_at' => optional($r->created_at)->toIso8601String(),
            'stats' => [
                'matched' => (int) ($stats->matched ?? 0), 'notified' => (int) ($stats->notified ?? 0), 'invited' => (int) ($stats->invited ?? 0),
                'interested' => (int) ($stats->interested ?? 0), 'declined' => (int) ($stats->declined ?? 0), 'booked' => (int) ($stats->booked ?? 0),
            ],
        ];
    }

    /** Artist / group rows with names resolved. */
    public function presentSlots(Requirement $r): array
    {
        $slots = $this->slotsOf($r);
        $ids = collect($slots)->flatMap(fn ($s) => array_merge($s['art_form_ids'], $s['sub_art_form_ids']))->filter()->unique()->values();
        $forms = $ids->isEmpty() ? collect() : DB::table('art_forms')->whereIn('id', $ids)->pluck('name', 'id');
        $langIds = collect($slots)->pluck('language_id')->filter()->unique()->values();
        $langs = $langIds->isEmpty() ? collect() : DB::table('art_languages')->whereIn('id', $langIds)->pluck('name', 'id');

        return collect($slots)->map(fn ($s) => [
            'art_form_ids' => $s['art_form_ids'],
            'art_forms' => collect($s['art_form_ids'])->map(fn ($id) => $forms[$id] ?? null)->filter()->values()->all(),
            'artist_type' => $s['artist_type'], 'artist_type_label' => self::ARTIST_TYPES[$s['artist_type']] ?? 'Any artist / group / institute',
            'sub_art_form_ids' => $s['sub_art_form_ids'],
            'sub_art_forms' => collect($s['sub_art_form_ids'])->map(fn ($id) => $forms[$id] ?? null)->filter()->values()->all(),
            'sub_art_form_id' => $s['sub_art_form_id'], 'sub_art_form' => $s['sub_art_form_id'] ? ($forms[$s['sub_art_form_id']] ?? null) : null,
            'language_id' => $s['language_id'], 'language' => $s['language_id'] ? ($langs[$s['language_id']] ?? null) : null,
            'performers_needed' => $s['performers_needed'],
        ])->all();
    }

    /** One line per artist / group row, e.g. "Kathak, Odissi – Individual Artist × 2 (Hindi)". */
    public function slotSummary(Requirement $r): string
    {
        return collect($this->presentSlots($r))->map(function ($s) {
            $forms = implode(', ', $s['art_forms']).($s['sub_art_forms'] ? ' ('.implode(', ', $s['sub_art_forms']).')' : '');

            return trim($forms.' – '.$s['artist_type_label'].($s['performers_needed'] ? ' × '.$s['performers_needed'] : '')
                .($s['language'] ? ' ('.$s['language'].')' : ''));
        })->implode('; ');
    }

    /** Linked artists of an opportunity with contact, response and booking. */
    public function matchRows(Requirement $r, ?string $filter = null): Collection
    {
        $q = BookingMatch::query()->where('requirement_id', $r->id)
            ->when($filter === 'interested', fn ($w) => $w->where('interest', 'interested'))
            ->when($filter === 'booked', fn ($w) => $w->whereNotNull('booking_status'))
            ->orderByRaw("CASE WHEN booking_status = 'confirmed' THEN 0 WHEN booking_status = 'completed' THEN 1 WHEN interest = 'interested' THEN 2 WHEN invited_at IS NOT NULL AND interest = 'pending' THEN 3 WHEN interest = 'pending' THEN 4 ELSE 5 END")
            ->orderBy('id')->limit(1000)->get();
        $info = $this->artistInfo($q->pluck('artist_id')->all());
        $q->each(fn (BookingMatch $m) => $m->setRelation('requirement', $r));

        return $q->map(fn (BookingMatch $m) => ($info[$m->artist_id] ?? ['id' => $m->artist_id, 'name' => '—']) + $this->matchState($m))->values();
    }

    public function matchState(BookingMatch $m): array
    {
        return [
            'match_id' => $m->id, 'source' => $m->source ?: 'matched', 'invited' => $m->isInvited(),
            'invited_at' => optional($m->invited_at)->toIso8601String(), 'invite_message' => $m->invite_message,
            'email_status' => $m->email_status, 'notified_at' => optional($m->notified_at)->toIso8601String(),
            'interest' => $m->interest, 'interest_label' => $m->interestLabel(),
            'interest_note' => $m->interest_note, 'responded_at' => optional($m->responded_at)->toIso8601String(),
            'booking_status' => $m->booking_status, 'booking_label' => BookingMatch::BOOKING_LABELS[$m->booking_status] ?? null,
            'confirmed_via' => $m->confirmed_via, 'confirmed_via_label' => BookingMatch::CONFIRMED_VIA[$m->confirmed_via] ?? null,
            'confirmed_on' => optional($m->confirmed_on)->toDateString(), 'agreed_fee' => $m->agreed_fee,
            'booking_remarks' => $m->booking_remarks, 'booked_at' => optional($m->booked_at)->toIso8601String(),
            'saved' => $m->saved_at !== null, 'rating' => $m->rating, 'feedback' => $m->feedback,
            'feedback_at' => optional($m->feedback_at)->toIso8601String(),
            // Feedback after the event (both sides).
            'partner_performed' => $m->partner_performed, 'artist_performed' => $m->artist_performed,
            'artist_rating' => $m->artist_rating, 'artist_feedback' => $m->artist_feedback,
            'artist_feedback_at' => optional($m->artist_feedback_at)->toIso8601String(),
            'completed_by' => $m->completed_by,
            'feedback_days' => config('portal.booking.feedback_days'),
            'feedback_open' => $m->requirement ? self::feedbackOpen($m, $m->requirement) : false,
            'feedback_due' => $m->requirement ? self::feedbackDue($m->requirement) : null,
        ];
    }

    /** id => [name, type, regno, email, mobile, location, art_forms, photo] for artist accounts (5, 6, 7). */
    public function artistInfo(array $ids): array
    {
        if (! $ids) {
            return [];
        }
        $rows = DB::table('users as u')
            ->leftJoin('artist_registrations as ar', 'ar.user_id', '=', 'u.id')
            ->leftJoin('artist_group_details as ag', 'ag.user_id', '=', 'u.id')
            ->leftJoin('artist_institution_details as ai', 'ai.user_id', '=', 'u.id')
            ->leftJoin('states as s', 's.id', '=', 'u.state')
            ->leftJoin('districts as d', 'd.id', '=', 'u.district')
            ->whereIn('u.id', $ids)
            ->get(['u.id', 'u.role_id', 'u.regno', 'u.email', 'u.mobile', 'u.full_name', 'u.account_name', 'u.city', 'u.verified_status',
                'ar.stage_name', 'ag.group_name', 'ai.institution_name',
                'ar.art_form_id as ind_art', 'ar.subgenre_id', 'ar.subgenre_ids', 'ag.art_form_id as grp_art', 'ai.art_form_id as org_art',
                'ar.profile_photo as ind_photo', 'ag.profile_photo as grp_photo', 'ai.institution_logo as org_photo',
                's.StateName as state_name', 'd.DistrictName as district_name']);
        $artNames = DB::table('art_forms')->pluck('name', 'id');
        $csv = fn ($v) => array_filter(array_map('intval', explode(',', (string) $v)));
        $out = [];
        foreach ($rows as $a) {
            $role = (int) $a->role_id;
            $artIds = match ($role) {
                6 => $csv($a->grp_art),
                7 => $csv($a->org_art),
                default => array_values(array_unique(array_filter([(int) $a->ind_art, ...$csv($a->subgenre_ids ?: $a->subgenre_id)]))),
            };
            $out[$a->id] = [
                'id' => $a->id,
                'name' => match ($role) {
                    6 => $a->group_name ?: ($a->account_name ?: $a->full_name),
                    7 => $a->institution_name ?: ($a->account_name ?: $a->full_name),
                    default => $a->stage_name ? "{$a->full_name} ({$a->stage_name})" : $a->full_name,
                },
                'role_id' => $role, 'type' => self::ARTIST_TYPES[$role] ?? '—', 'regno' => $a->regno, 'email' => $a->email, 'mobile' => $a->mobile,
                'accredited' => (int) $a->verified_status === 1, 'verified_status' => (int) $a->verified_status,
                'location' => collect([$a->city, $a->district_name, $a->state_name])->filter()->unique()->implode(', '),
                'art_forms' => collect($artIds)->map(fn ($id) => $artNames[$id] ?? null)->filter()->values(),
                'photo' => $this->uploadUrl(match ($role) { 6 => $a->grp_photo, 7 => $a->org_photo, default => $a->ind_photo }),
            ];
        }

        return $out;
    }

    public function artistNames(array $ids): array
    {
        return collect($this->artistInfo($ids))->map(fn ($a) => $a['name'])->all();
    }

    /** Name, type and verification of the account that posted an opportunity. */
    public function partnerInfo(int $userId): array
    {
        // Zonal Cultural Centre (8) / Cultural Centre (12): the centre itself, a government body.
        $centre = DB::table('users')->where('id', $userId)->whereIn('role_id', [8, 12])->first(['role_id', 'account_name', 'full_name']);
        if ($centre) {
            return ['name' => (string) ($centre->account_name ?: $centre->full_name),
                'type' => (int) $centre->role_id === 8 ? 'Zonal Cultural Centre' : 'Cultural Centre', 'verified' => true];
        }
        $p = EngagementPartnerProfile::query()->where('user_id', $userId)->first(['organisation_name', 'partner_type', 'verified_at']);
        if ($p) {
            return ['name' => $p->organisation_name, 'type' => $p->partner_type, 'verified' => $p->verified_at !== null];
        }

        // Opportunities posted by role 7 accounts before Engagement Partners existed.
        return ['name' => (string) (DB::table('artist_institution_details')->where('user_id', $userId)->value('institution_name')
            ?: DB::table('users')->where('id', $userId)->value('full_name')), 'type' => null, 'verified' => false];
    }

    public function organisationName(int $userId): string
    {
        return $this->partnerInfo($userId)['name'];
    }

    // --------------------------------------------------------------- emails

    private function notifyInterest(BookingMatch $m): void
    {
        if ($m->interest !== 'interested') {
            return;
        }
        $r = $m->requirement;
        $a = $this->artistInfo([$m->artist_id])[$m->artist_id] ?? null;
        if (! $a) {
            return;
        }
        $to = collect([$r->contact_email, DB::table('users')->where('id', $r->organisation_id)->value('email')])->filter()->unique();
        foreach ($to as $email) {
            $this->email->send($email, BookingInterestMail::class, [
                $r->contact_name, $a['name'], $a['type'], $a['email'], $a['mobile'], $m->interest_note,
                ['Opportunity' => $r->title, 'Reference' => $r->reference, 'Event date' => $this->dateRange($r), 'Response' => $m->interestLabel()],
                \App\Support\ConsoleUrl::to('/requirements/view?id='.$r->id),
            ], (bool) config('mail_notifications.booking_interest', true));
        }
    }

    private function notifyBooking(BookingMatch $m, string $status): void
    {
        $r = $m->requirement;
        $artist = User::query()->find($m->artist_id);
        if (! $artist?->email) {
            return;
        }
        $details = $this->mailDetails($r);
        if ($status === 'confirmed') {
            $details += [
                'Confirmed via' => BookingMatch::CONFIRMED_VIA[$m->confirmed_via] ?? null,
                'Confirmed on' => optional($m->confirmed_on)->format('d M Y'),
                'Agreed fee (between you and the organiser)' => $m->agreed_fee,
            ];
        }
        $this->email->send($artist->email, BookingStatusMail::class, [
            $this->artistNames([$artist->id])[$artist->id] ?? $artist->full_name, $status, $details, $m->booking_remarks,
            \App\Support\ConsoleUrl::to('/opportunities/view?id='.$r->id),
        ], (bool) config('mail_notifications.booking_status', true));

        // SMS (Administration -> Email & SMS Templates): booking confirmed.
        if ($status === 'confirmed') {
            app(MessageTemplateService::class)->sendSms((string) $artist->mobile, 'booking_confirmed', [
                'Recipient Name' => (string) $artist->full_name, 'Event Name' => Str::limit((string) $r->title, 60),
                'Event ID' => (string) $r->reference, 'Date' => (string) ($details['Event date'] ?? ''),
            ]);
        }
    }

    /** Label => value rows for the emails. */
    public function mailDetails(Requirement $r): array
    {
        return [
            'Requirement' => $r->title,
            'Reference' => $r->reference,
            'Organised by' => $this->organisationName($r->organisation_id),
            'Event category' => $r->programme_type,
            'Artists / groups required' => $this->slotSummary($r),
            'Event date' => $this->dateRange($r).($r->event_time ? ', '.$r->event_time.($r->end_time ? ' – '.$r->end_time : '') : ''),
            'Venue' => collect([$r->venue, $r->city, $this->name('districts', 'DistrictName', $r->district_id), $this->name('states', 'StateName', $r->state_id)])->filter()->unique()->implode(', '),
            'Venue location' => $r->venue_map_url,
            'Honorarium (mutually agreed amount)' => $r->budget,
            'Respond by' => optional($r->respond_by)->format('d M Y'),
            'Contact' => trim($r->contact_name.' · '.$r->contact_mobile.' · '.$r->contact_email, ' ·'),
        ];
    }

    public function dateRange(Requirement $r): string
    {
        $from = optional($r->event_date)->format('d M Y');
        $to = optional($r->event_end_date)->format('d M Y');

        return $to && $to !== $from ? "{$from} – {$to}" : (string) $from;
    }

    private function name(string $table, string $col, $id): ?string
    {
        return $id ? DB::table($table)->where('id', (int) $id)->value($col) : null;
    }

    public function frontendUrl(string $path): string
    {
        return rtrim((string) config('app.frontend_url', config('app.url')), '/').$path;
    }
}
