<?php

namespace App\Http\Controllers\Api\V1\Partner;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Models\BookingMatch;
use App\Models\BookingRequirement as Requirement;
use App\Services\BookingService;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/**
 * Engagement Partner opportunities (module /requirements, "My Opportunities").
 *
 *   GET    /partner/requirements                       mine (status, search, page) + counts
 *   GET    /partner/requirements/options               form options, contact defaults, can_post
 *   GET    /partner/requirements/match-count           how many artists match the criteria now
 *   GET    /partner/requirements/{id}                  opportunity + linked artists + media
 *   POST   /partner/requirements/otp/{channel}/send    { email } | { mobile }   OTP for the contact details
 *   POST   /partner/requirements/otp/{channel}/verify  { email|mobile, otp } -> { otp_token }
 *   POST   /partner/requirements                       create  { ..., action: draft|publish,
 *                                                      contact_email_otp_token, contact_mobile_otp_token }
 *   PUT    /partner/requirements/{id}                  update  { ..., action: draft|publish }
 *   POST   /partner/requirements/{id}/status           { action: close|cancel|reopen, reason }
 *   DELETE /partner/requirements/{id}                  drafts only
 *   POST   /partner/requirements/{id}/invite           { artist_ids[], message }  engagement requests
 *   POST   /partner/requirements/{id}/matches/{m}/booking    record a booking confirmed on call / email
 *   PATCH  /partner/requirements/{id}/matches/{m}/booking    { status: completed|cancelled, remarks }
 *   POST   /partner/requirements/{id}/matches/{m}/feedback   { rating 1-5, feedback }
 *   POST   /partner/requirements/{id}/media            photo / video upload or YouTube link
 *   DELETE /partner/requirements/{id}/media/{mediaId}
 */
class RequirementController extends Controller
{
    use ApiResponse, ConsoleScope, PartnerScope;

    public function __construct(private readonly BookingService $bookings, private readonly OtpService $otp) {}

    public function index(Request $request): JsonResponse
    {
        $partner = $this->partner($request);
        $f = $request->validate([
            'status' => ['nullable', Rule::in(array_keys(Requirement::STATUS_LABELS))],
            'search' => ['nullable', 'string', 'max:100'],
            'live'   => ['nullable', 'boolean'],
            'page'   => ['nullable', 'integer', 'min:1'],
        ]);
        $base = Requirement::query()->where('organisation_id', $partner->id)
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('title', 'ilike', "%{$s}%")->orWhere('reference', 'ilike', "%{$s}%")));
        $counts = (clone $base)->select('status', DB::raw('COUNT(*) as total'))->groupBy('status')->pluck('total', 'status');
        $q = (clone $base)->when($f['status'] ?? null, fn ($q, $s) => $q->where('status', $s))
            ->when($request->boolean('live'), fn ($q) => $q->whereIn('status', [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED])->whereDate('event_date', '>=', now()->toDateString()))
            // Newest first; the "live" picker (Send Engagement Request) lists by event date.
            ->when($request->boolean('live'), fn ($q) => $q->orderBy('event_date'), fn ($q) => $q->orderByDesc('created_at')->orderByDesc('id'));
        $page = $q->paginate($request->boolean('live') ? 100 : 15, ['*'], 'page', (int) ($f['page'] ?? 1));

        return $this->success([
            'items'    => collect($page->items())->map(fn ($r) => $this->bookings->present($r))->values(),
            'meta'     => self::pageMeta($page),
            'counts'   => collect(Requirement::STATUS_LABELS)->map(fn ($l, $k) => (int) ($counts[$k] ?? 0)),
            'can_post' => $this->canPost($partner),
        ]);
    }

    public function options(Request $request): JsonResponse
    {
        $partner = $this->partner($request);
        $p = $this->profile($partner);

        return $this->success([
            'options'  => $this->bookings->options(),
            'defaults' => [
                'contact_name' => $p->contact_person ?: $partner->full_name, 'contact_mobile' => $p->contact_number ?: $partner->mobile,
                'contact_email' => $p->official_email ?: $partner->email,
                'state_id' => $p->state_id ? (string) $p->state_id : '', 'district_id' => $p->district_id ? (string) $p->district_id : '',
                'city' => $p->city ?? '',
            ],
            'can_post' => $this->canPost($partner),
            // Contact email / mobile must be OTP-verified to publish (when the channel is on).
            'otp' => ['email' => OtpService::enabled('email'), 'mobile' => OtpService::enabled('mobile')],
        ]);
    }

    /** POST /partner/requirements/otp/{channel}/send  { email } | { mobile } */
    public function sendOtp(Request $request, string $channel): JsonResponse
    {
        $this->partner($request);
        $value = $this->otpIdentifier($request, $channel);

        return $this->otpResponse($this->otp->send($channel, $value, OtpService::PURPOSE_OPPORTUNITY));
    }

    /** POST /partner/requirements/otp/{channel}/verify  { email|mobile, otp } -> { otp_token } */
    public function verifyOtp(Request $request, string $channel): JsonResponse
    {
        $partner = $this->partner($request);
        $value = $this->otpIdentifier($request, $channel);
        $data = $request->validate(['otp' => ['required', 'digits:6']], ['otp.required' => 'Please enter the 6-digit OTP.', 'otp.digits' => 'The OTP must be 6 digits.']);

        return $this->otpResponse($this->otp->verify($channel, $value, $data['otp'], OtpService::PURPOSE_OPPORTUNITY, (string) $partner->id));
    }

    public function matchCount(Request $request): JsonResponse
    {
        $this->partner($request);
        // slots: JSON list of artist / group rows (art_form_ids[], artist_type, sub_art_form_ids[], language_id).
        if (is_string($request->query('slots'))) {
            $request->merge(['slots' => json_decode($request->query('slots'), true) ?: []]);
        }
        $c = $request->validate([
            'slots' => ['nullable', 'array', 'max:'.BookingService::MAX_SLOTS],
            'slots.*.art_form_ids' => ['required', 'array', 'max:10'], 'slots.*.art_form_ids.*' => ['integer'],
            'slots.*.sub_art_form_ids' => ['nullable', 'array', 'max:30'], 'slots.*.sub_art_form_ids.*' => ['integer'],
            'slots.*.sub_art_form_id' => ['nullable', 'integer'], 'slots.*.artist_type' => ['nullable', Rule::in(['5', '6', '7', 5, 6, 7])],
            'slots.*.language_id' => ['nullable', 'integer'],
            'art_form_id' => ['nullable', 'integer'], 'sub_art_form_id' => ['nullable', 'integer'],
            'artist_type' => ['nullable', Rule::in(['5', '6', '7'])], 'language_id' => ['nullable', 'integer'],
            'match_scope' => ['required', Rule::in(array_keys(Requirement::SCOPES))],
            'state_id' => ['nullable', 'integer'], 'district_id' => ['nullable', 'integer'],
        ]);

        return $this->success(['count' => $this->bookings->matchCount($c)]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $this->bookings->autoComplete();
        $r = $this->mine($request, $id);

        // Artist contact details are shared once the artist has accepted / said
        // they are interested, or is booked; until then the partner waits for the reply.
        $matches = $this->bookings->matchRows($r)->map(function (array $m) {
            if ($m['interest'] !== 'interested' && $m['booking_status'] === null) {
                $m['email'] = null;
                $m['mobile'] = null;
            }

            return $m;
        });

        return $this->success([
            'requirement' => $this->bookings->present($r),
            'matches'     => $matches,
            'media'       => $this->media($r),
            'editable'    => $this->editable($r),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $partner = $this->partner($request);
        if (! $this->canPost($partner)) {
            return $this->error('Please complete your organisation details in Update Profile before posting opportunities.', 403, 'profile_incomplete');
        }
        $publish = $request->input('action') === 'publish';
        $data = $this->bookings->validate($request, $publish, $publish);
        if ($fail = $this->verifyContacts($request, $partner, null, $data, $publish, $verified)) {
            return $fail;
        }
        $r = $this->bookings->save($partner, null, $data, $publish);
        $this->rememberVerified($r, $verified);

        return $this->success($this->bookings->present($r), $this->savedMessage($r, $publish), 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $r = $this->mine($request, $id);
        if (! $this->editable($r)) {
            return $this->error('This opportunity can no longer be edited.', 422, 'not_editable');
        }
        $publish = $request->input('action') === 'publish';
        $partner = $this->partner($request);
        $data = $this->bookings->validate($request, $publish, $publish && $r->status === Requirement::STATUS_DRAFT);
        if ($fail = $this->verifyContacts($request, $partner, $r, $data, $publish, $verified)) {
            return $fail;
        }
        $r = $this->bookings->save($partner, $r, $data, $publish);
        $this->rememberVerified($r, $verified);

        return $this->success($this->bookings->present($r), $this->savedMessage($r, $publish));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $r = $this->mine($request, $id);
        $data = $request->validate([
            'action' => ['required', Rule::in(['close', 'cancel', 'reopen'])],
            'reason' => ['nullable', 'string', 'max:1000', Rule::requiredIf(fn () => $request->input('action') === 'cancel')],
        ], ['reason.required' => 'Please give the reason for cancelling; booked artists are informed.']);
        $r = $this->bookings->changeStatus($r, $data['action'], $data['reason'] ?? null, $request->user());

        return $this->success($this->bookings->present($r), match ($data['action']) {
            'close' => 'Opportunity closed. Artists can no longer respond.',
            'cancel' => 'Opportunity cancelled. Booked artists have been informed.',
            default => 'Opportunity reopened.',
        });
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $r = $this->mine($request, $id);
        if ($r->status !== Requirement::STATUS_DRAFT) {
            return $this->error('Only drafts can be deleted. Close or cancel a published opportunity instead.', 422, 'not_draft');
        }
        $r->delete();

        return $this->success(null, 'Draft deleted.');
    }

    public function invite(Request $request, int $id): JsonResponse
    {
        $r = $this->mine($request, $id);
        $data = $request->validate([
            'artist_ids'   => ['required', 'array', 'min:1', 'max:50'],
            'artist_ids.*' => ['integer'],
            'message'      => ['nullable', 'string', 'max:1000'],
        ], ['artist_ids.required' => 'Select at least one artist.']);
        $result = $this->bookings->invite($r, $data['artist_ids'], $data['message'] ?? null);
        $msg = $result['invited']
            ? "Engagement request sent to {$result['invited']} artist(s). They are informed by email and in their dashboard."
            : 'No engagement request was sent.';
        if ($result['skipped']) {
            $msg .= ' '.count($result['skipped']).' could not be invited: '.implode(' ', array_unique(array_values($result['skipped'])));
        }

        return $result['invited']
            ? $this->success($result, $msg)
            : $this->error($msg, 422, 'not_invited', ['artist_ids' => [$msg]]);
    }

    public function book(Request $request, int $id, int $matchId): JsonResponse
    {
        $r = $this->mine($request, $id);
        $m = BookingMatch::query()->where('requirement_id', $r->id)->findOrFail($matchId);
        $data = $request->validate([
            'confirmed_via' => ['required', Rule::in(array_keys(BookingMatch::CONFIRMED_VIA))],
            'confirmed_on'  => ['required', 'date', 'before_or_equal:today'],
            'agreed_fee'    => ['nullable', 'string', 'max:100'],
            'remarks'       => ['nullable', 'string', 'max:2000'],
        ], ['confirmed_on.before_or_equal' => 'The confirmation date cannot be in the future.'], ['confirmed_via' => 'confirmed via', 'confirmed_on' => 'confirmation date']);
        $m = $this->bookings->confirm($m, $data, $request->user());

        return $this->success($this->bookings->matchState($m->fresh()), 'Booking recorded as confirmed. The artist has been informed by email.');
    }

    public function updateBooking(Request $request, int $id, int $matchId): JsonResponse
    {
        $r = $this->mine($request, $id);
        $m = BookingMatch::query()->where('requirement_id', $r->id)->findOrFail($matchId);
        $data = $request->validate([
            'status'  => ['required', Rule::in(['completed', 'cancelled'])],
            'remarks' => ['nullable', 'string', 'max:2000', Rule::requiredIf(fn () => $request->input('status') === 'cancelled')],
        ], ['remarks.required' => 'Please give the reason for cancelling; it is sent to the artist.']);
        $m = $this->bookings->updateBooking($m, $data['status'], $data['remarks'] ?? null);

        return $this->success($this->bookings->matchState($m->fresh()), $data['status'] === 'completed'
            ? 'Booking marked as completed. You can now give feedback and upload event photos / videos.' : 'Booking cancelled. The artist has been informed by email.');
    }

    public function feedback(Request $request, int $id, int $matchId): JsonResponse
    {
        $r = $this->mine($request, $id);
        $m = BookingMatch::query()->where('requirement_id', $r->id)->findOrFail($matchId);
        $m->setRelation('requirement', $r);
        $d = $this->bookings->validateFeedback($request, 'the artist');
        $m = $this->bookings->feedback($m, $d['performed'], $d['rating'], $d['feedback']);

        return $this->success($this->bookings->matchState($m->fresh()), 'Thank you. Your feedback has been saved and shared with the artist.');
    }

    public function uploadMedia(Request $request, int $id): JsonResponse
    {
        $r = $this->mine($request, $id);
        abort_if($r->status === Requirement::STATUS_DRAFT, 422, 'Publish the opportunity before adding event media.');
        $data = $request->validate([
            'media_type' => ['required', Rule::in(['photo', 'video', 'youtube'])],
            'file'       => ['required_unless:media_type,youtube', 'nullable', 'file',
                $request->input('media_type') === 'video' ? 'mimetypes:video/mp4,video/webm' : 'mimes:jpg,jpeg,png,webp',
                $request->input('media_type') === 'video' ? 'max:51200' : 'max:5120'],
            'url'        => ['required_if:media_type,youtube', 'nullable', 'url:https', 'max:500', 'regex:#^https://(www\.)?(youtube\.com|youtu\.be)/#i'],
            'caption'    => ['nullable', 'string', 'max:255'],
        ], ['url.regex' => 'Enter a YouTube link (https://www.youtube.com/... or https://youtu.be/...).', 'file.max' => 'Photos may be up to 5 MB and videos up to 50 MB.']);
        abort_if(DB::table('booking_media')->where('requirement_id', $r->id)->count() >= 30, 422, 'You can add up to 30 photos / videos per event.');

        DB::table('booking_media')->insert([
            'requirement_id' => $r->id, 'uploaded_by' => $request->user()->id, 'media_type' => $data['media_type'],
            'path' => $data['media_type'] !== 'youtube' ? $request->file('file')->store('event-media', 'public_uploads') : null,
            'url' => $data['media_type'] === 'youtube' ? $data['url'] : null, 'caption' => $data['caption'] ?? null,
            'created_at' => now(), 'updated_at' => now(),
        ]);

        return $this->success($this->media($r), 'Event media added.', 201);
    }

    public function deleteMedia(Request $request, int $id, int $mediaId): JsonResponse
    {
        $r = $this->mine($request, $id);
        $m = DB::table('booking_media')->where('requirement_id', $r->id)->where('id', $mediaId)->first();
        abort_unless($m, 404);
        DB::table('booking_media')->where('id', $m->id)->delete();
        if ($m->path) {
            Storage::disk('public_uploads')->delete($m->path);
        }

        return $this->success($this->media($r), 'Media removed.');
    }

    // ------------------------------------------------------------------

    /** Media of an opportunity (also used by the artist and admin views). */
    public function media(Requirement $r): array
    {
        return DB::table('booking_media')->where('requirement_id', $r->id)->orderBy('id')->get()
            ->map(fn ($m) => ['id' => $m->id, 'type' => $m->media_type, 'url' => $m->path ? $this->uploadUrl($m->path) : $m->url, 'caption' => $m->caption])
            ->values()->all();
    }

    /**
     * Posting an event: the contact email and mobile shown to artists must be
     * OTP-verified (each channel when switched on in config/otp.php) when
     *  - a new or draft opportunity is published, or
     *  - a published one changes its contact email / mobile (that channel only).
     * Saving a draft needs no OTP, but a contact verified before saving the draft
     * is remembered ({field}_verified_at), so publishing that draft later needs
     * no new OTP while the email / mobile are unchanged. Tokens are checked first
     * and spent only when every required one is valid.
     * Returns an error response, or null when OK; $verified gets the
     * {field}_verified_at values to store on the opportunity after saving.
     */
    /** Stores which contacts are OTP-verified, so a verified draft can be published without a new OTP. */
    private function rememberVerified(Requirement $r, ?array $verified): void
    {
        if ($verified) {
            $r->forceFill($verified)->save();
        }
    }

    private function verifyContacts(Request $request, $partner, ?Requirement $r, array $data, bool $publish, ?array &$verified = null): ?JsonResponse
    {
        $verified = [];
        $publishing = $publish && (! $r || $r->status === Requirement::STATUS_DRAFT);
        $live = $r && in_array($r->status, [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED], true);
        $scope = (string) $partner->id;
        $errors = [];
        $tokens = [];

        foreach (['email' => 'contact_email', 'mobile' => 'contact_mobile'] as $channel => $field) {
            if (! OtpService::enabled($channel)) {
                continue;
            }
            $changed = ! $r || OtpService::normalise($channel, (string) $r->{$field}) !== OtpService::normalise($channel, (string) ($data[$field] ?? ''));
            // Already verified for this exact value (e.g. before the draft was saved).
            $stored = ! $changed && $r->{"{$field}_verified_at"};
            $token = $request->input("{$field}_otp_token");
            $tokenOk = $token && $this->otp->check($channel, $token, (string) $data[$field], OtpService::PURPOSE_OPPORTUNITY, $scope);

            if (($publishing || ($live && $changed)) && ! $stored && ! $tokenOk) {
                $errors["{$field}_otp"] = [$channel === 'email'
                    ? 'Please verify the contact email with the OTP before publishing.'
                    : 'Please verify the contact mobile number with the OTP before publishing.'];
            }
            if ($tokenOk) {
                $tokens[$channel] = [$field, $token];
                $verified["{$field}_verified_at"] = now();
            } elseif (! $stored) {
                $verified["{$field}_verified_at"] = null; // new / changed value, not verified yet
            }
        }
        if ($errors) {
            return $this->error('Please verify the contact details with the OTP.', 422, 'validation_error', $errors);
        }
        foreach ($tokens as $channel => [$field, $token]) {
            $this->otp->consume($channel, $token, (string) $data[$field], OtpService::PURPOSE_OPPORTUNITY, $scope);
        }

        return null;
    }

    private function otpIdentifier(Request $request, string $channel): string
    {
        abort_unless(isset(OtpService::CHANNELS[$channel]), 404, 'Unknown OTP channel.');
        abort_unless(OtpService::enabled($channel), 404, ucfirst($channel).' OTP verification is switched off.');
        $rules = $channel === 'email' ? ['required', 'email:rfc', 'max:191'] : ['required', 'regex:/^[6-9][0-9]{9}$/'];
        $data = $request->validate([$channel => $rules], [
            'email.required' => 'Please enter the contact email.', 'email.email' => 'Please enter a valid email address.',
            'mobile.required' => 'Please enter the contact mobile number.', 'mobile.regex' => 'Please enter a valid 10-digit Indian mobile number.',
        ]);

        return OtpService::normalise($channel, (string) $data[$channel]);
    }

    private function otpResponse(array $r): JsonResponse
    {
        return $r['ok'] ? $this->success($r['data'], $r['message']) : $this->error($r['message'], $r['status'], $r['code'], $r['errors'] ?: null);
    }

    private function canPost($partner): bool
    {
        return (int) $partner->active === 1 && $this->profile($partner)->completed_at !== null;
    }

    private function editable(Requirement $r): bool
    {
        return in_array($r->status, [Requirement::STATUS_DRAFT, Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED], true)
            && $r->event_date->endOfDay()->isFuture();
    }

    private function savedMessage(Requirement $r, bool $publish): string
    {
        if ($r->status === Requirement::STATUS_DRAFT) {
            return 'Opportunity saved as a draft. Publish it to notify matching artists.';
        }
        if ($r->visibility === 'invite_only') {
            $n = $r->matches()->whereNotNull('invited_at')->count();

            return $publish
                ? "Opportunity published as invite only. Engagement request sent to {$n} selected artist(s) by email and SMS."
                : 'Opportunity updated.';
        }
        $n = $r->matches()->count();

        return $publish
            ? "Opportunity published. {$n} matching artist(s) are being notified by email."
            : "Opportunity updated. Matching artists: {$n}; newly matched artists are notified by email.";
    }
}
