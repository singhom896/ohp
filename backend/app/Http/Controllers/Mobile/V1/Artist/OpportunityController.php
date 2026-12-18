<?php

namespace App\Http\Controllers\Mobile\V1\Artist;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\BookingMatch;
use App\Models\BookingRequirement as Requirement;
use App\Services\ArtistCalendarService;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Artist side of opportunities and availability.
 *
 *   GET  artist/opportunities?tab=open|requests|bookings|saved|history|all
 *   GET  artist/opportunities/{id}
 *   POST artist/opportunities/{id}/interest   { interest: interested|not_available, note? }
 *   POST artist/opportunities/{id}/save       { saved: bool }
 *   POST artist/opportunities/{id}/feedback   { performed, rating?, feedback? }  (after the event)
 *   GET  artist/calendar?month=Y-m
 *   PUT  artist/calendar                      { dates[], status: available|unavailable|clear, note? }
 */
class OpportunityController extends MobileController
{
    public const TABS = ['open', 'requests', 'bookings', 'saved', 'history', 'all'];

    public function __construct(private readonly BookingService $bookings, private readonly ArtistCalendarService $calendar) {}

    public function index(Request $request): JsonResponse
    {
        $artist = $this->artistUser($request);
        $this->bookings->autoComplete();
        $f = $request->validate(['tab' => ['nullable', Rule::in(self::TABS)], 'page' => ['nullable', 'integer', 'min:1']]);
        $tab = $f['tab'] ?? 'open';
        $today = now()->toDateString();

        $base = BookingMatch::query()->where('booking_matches.artist_id', $artist->id)
            ->join('booking_requirements as r', 'r.id', '=', 'booking_matches.requirement_id')
            ->where('r.status', '!=', Requirement::STATUS_DRAFT);
        $live = fn ($q) => $q->whereIn('r.status', [Requirement::STATUS_OPEN, Requirement::STATUS_BOOKED])->whereDate('r.event_date', '>=', $today);
        $tabs = [
            'open' => fn ($q) => $live($q)->whereNull('booking_matches.booking_status'),
            'requests' => fn ($q) => $live($q)->whereNotNull('booking_matches.invited_at')->where('booking_matches.interest', 'pending')->whereNull('booking_matches.booking_status'),
            'bookings' => fn ($q) => $q->where('booking_matches.booking_status', 'confirmed'),
            'saved' => fn ($q) => $q->whereNotNull('booking_matches.saved_at'),
            'history' => fn ($q) => $q->where(fn ($w) => $w->whereIn('booking_matches.booking_status', ['completed', 'not_performed', 'cancelled'])
                ->orWhere(fn ($x) => $x->whereNull('booking_matches.booking_status')
                    ->where(fn ($y) => $y->whereDate('r.event_date', '<', $today)->orWhereIn('r.status', [Requirement::STATUS_CLOSED, Requirement::STATUS_CANCELLED]))
                    ->where('booking_matches.interest', '!=', 'pending'))),
            'all' => fn ($q) => $q,
        ];

        $counts = collect($tabs)->map(fn ($fn) => $fn(clone $base)->count())->all();
        $order = in_array($tab, ['open', 'requests', 'bookings', 'saved'], true) ? 'asc' : 'desc';
        $page = $tabs[$tab](clone $base)->select('booking_matches.*')->orderBy('r.event_date', $order)
            ->paginate($this->perPage($request, 15), ['*'], 'page', (int) ($f['page'] ?? 1));
        $reqs = Requirement::query()->whereIn('id', collect($page->items())->pluck('requirement_id'))->get()->keyBy('id');

        return $this->ok([
            'items' => collect($page->items())->map(fn (BookingMatch $m) => [
                'requirement' => $this->summary($reqs[$m->requirement_id]),
                'mine' => $this->bookings->matchState($m->setRelation('requirement', $reqs[$m->requirement_id])),
            ])->values(),
            'meta' => $this->meta($page),
            'counts' => $counts,
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $this->bookings->autoComplete();
        $m = $this->match($request, $id);
        $r = $m->requirement;
        $data = $this->bookings->present($r);
        unset($data['stats']);
        $booked = in_array($m->booking_status, ['confirmed', 'completed'], true);

        return $this->ok([
            'requirement' => $data,
            'mine' => $this->bookings->matchState($m),
            'media' => $booked ? DB::table('booking_media')->where('requirement_id', $r->id)->orderBy('id')->get()
                ->map(fn ($x) => ['id' => $x->id, 'type' => $x->media_type, 'url' => $x->path ? $this->uploadUrl($x->path) : $x->url, 'caption' => $x->caption])
                ->values() : [],
            'can_respond' => $r->isLive() && ! $booked,
        ]);
    }

    public function interest(Request $request, int $id): JsonResponse
    {
        $m = $this->match($request, $id);
        $data = $request->validate([
            'interest' => ['required', Rule::in(['interested', 'not_available'])],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);
        $m = $this->bookings->respond($m, $data['interest'], $data['note'] ?? null);
        $invited = $m->isInvited();

        return $this->ok($this->bookings->matchState($m->fresh()), match (true) {
            $data['interest'] === 'interested' && $invited => 'Request accepted. The organiser has been informed and will confirm the booking with you.',
            $data['interest'] === 'interested' => 'Thank you. The organiser has been told that you are interested.',
            $invited => 'Request declined. The organiser has been informed.',
            default => 'Your response has been saved.',
        });
    }

    /** After the event: "Did you perform on that date?" + rating of the organiser (as the web). */
    public function feedback(Request $request, int $id): JsonResponse
    {
        $m = $this->match($request, $id);
        $d = $this->bookings->validateFeedback($request, 'the organiser');
        $m = $this->bookings->artistFeedback($m, $d['performed'], $d['rating'], $d['feedback']);

        return $this->ok($this->bookings->matchState($m->fresh('requirement')), 'Thank you. Your feedback has been saved and shared with the organiser.');
    }

    public function save(Request $request, int $id): JsonResponse
    {
        $m = $this->match($request, $id);
        $saved = $request->boolean('saved');
        $m->update(['saved_at' => $saved ? now() : null]);

        return $this->ok($this->bookings->matchState($m->fresh()), $saved ? 'Opportunity saved.' : 'Removed from saved opportunities.');
    }

    // ------------------------------------------------------------- calendar

    public function calendar(Request $request): JsonResponse
    {
        $artist = $this->artistUser($request);
        $data = $request->validate(['month' => ['nullable', 'date_format:Y-m']]);
        [$from, $to] = $this->calendar->range($data['month'] ?? null);

        return $this->ok([
            'month' => substr($from, 0, 7),
            'today' => now()->toDateString(),
            'last_day' => ArtistCalendarService::lastDay(),
            'days' => $this->calendar->days($artist->id, $from, $to)->values(),
            'bookings' => $this->calendar->bookings($artist->id, $from, $to)->values(),
        ]);
    }

    public function updateCalendar(Request $request): JsonResponse
    {
        $artist = $this->artistUser($request);
        $data = $request->validate([
            'dates' => ['required', 'array', 'min:1', 'max:400'],
            'dates.*' => ['required', 'distinct', 'date_format:Y-m-d', 'after_or_equal:'.now()->toDateString(), 'before_or_equal:'.ArtistCalendarService::lastDay()],
            'status' => ['required', Rule::in(['available', 'unavailable', 'clear'])],
            'note' => ['nullable', 'string', 'max:200'],
        ], [
            'dates.required' => 'Please select at least one date.',
            'dates.*.after_or_equal' => 'Past dates cannot be changed.',
            'dates.*.before_or_equal' => 'Availability can be set up to '.config('portal.booking.calendar_months').' months ahead.',
        ]);

        $booked = $this->calendar->bookedDates($artist->id, min($data['dates']), max($data['dates']));
        $dates = array_values(array_diff($data['dates'], $booked));
        $skipped = count($data['dates']) - count($dates);
        if (! $dates) {
            return $this->fail('The selected dates already have a confirmed booking.', 422, 'validation_error', ['dates' => ['The selected dates already have a confirmed booking.']]);
        }

        if ($data['status'] === 'clear') {
            DB::table('artist_availabilities')->where('user_id', $artist->id)->whereIn('day', $dates)->delete();
        } else {
            $now = now();
            DB::table('artist_availabilities')->upsert(
                array_map(fn ($d) => ['user_id' => $artist->id, 'day' => $d, 'status' => $data['status'], 'note' => $data['note'] ?? null,
                    'created_at' => $now, 'updated_at' => $now], $dates),
                ['user_id', 'day'],
                ['status', 'note', 'updated_at']
            );
        }

        $n = count($dates);
        $what = ['available' => 'marked as available', 'unavailable' => 'marked as not available', 'clear' => 'cleared'][$data['status']];
        $message = $n.' '.($n === 1 ? 'day' : 'days')." {$what}.".($skipped ? " {$skipped} booked ".($skipped === 1 ? 'day was' : 'days were').' not changed.' : '');

        return $this->ok(['updated' => $n, 'skipped' => $skipped], $message);
    }

    // ---------------------------------------------------------------------

    private function match(Request $request, int $requirementId): BookingMatch
    {
        return BookingMatch::query()->with('requirement')->where('artist_id', $this->artistUser($request)->id)
            ->where('requirement_id', $requirementId)
            ->whereHas('requirement', fn ($q) => $q->where('status', '!=', Requirement::STATUS_DRAFT))
            ->firstOrFail();
    }

    private function summary(Requirement $r): array
    {
        $p = $this->bookings->partnerInfo($r->organisation_id);

        return [
            'id' => $r->id, 'reference' => $r->reference, 'title' => $r->title, 'status' => $r->status,
            'status_label' => Requirement::STATUS_LABELS[$r->status] ?? $r->status, 'live' => $r->isLive(),
            'organisation' => $p['name'], 'organisation_type' => $p['type'], 'organisation_verified' => $p['verified'],
            'art_form' => collect($this->bookings->presentSlots($r))->pluck('art_forms')->flatten()->unique()->implode(', '),
            'event_date' => optional($r->event_date)->toDateString(), 'event_end_date' => optional($r->event_end_date)->toDateString(),
            'event_time' => $r->event_time, 'end_time' => $r->end_time, 'venue' => $r->venue, 'city' => $r->city, 'budget' => $r->budget,
            'respond_by' => optional($r->respond_by)->toDateString(), 'programme_type' => $r->programme_type,
        ];
    }
}
