<?php

namespace App\Http\Controllers\Api\V1\Artist;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\ArtistCalendarService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * My Calendar (module /calendar): the days on which an Individual Artist,
 * Artist Group or Organisation is available to perform. Engagement Partners
 * see it on the artist's profile (without notes or booking details).
 *
 *   GET /artist/calendar?month=YYYY-MM
 *   PUT /artist/calendar   { dates: [YYYY-MM-DD], status: available|unavailable|clear, note }
 */
class CalendarController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly ArtistCalendarService $calendar) {}

    public function index(Request $request): JsonResponse
    {
        $artist = $this->artist($request);
        $data = $request->validate(['month' => ['nullable', 'date_format:Y-m']]);
        [$from, $to] = $this->calendar->range($data['month'] ?? null);

        return $this->success([
            'month' => substr($from, 0, 7),
            'today' => now()->toDateString(),
            'last_day' => ArtistCalendarService::lastDay(),
            'months_ahead' => config('portal.booking.calendar_months'),
            'days' => $this->calendar->days($artist->id, $from, $to),
            'bookings' => $this->calendar->bookings($artist->id, $from, $to),
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $artist = $this->artist($request);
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

        // Days with a confirmed booking are locked.
        $booked = $this->calendar->bookedDates($artist->id, min($data['dates']), max($data['dates']));
        $dates = array_values(array_diff($data['dates'], $booked));
        $skipped = count($data['dates']) - count($dates);
        if (! $dates) {
            return $this->error('The selected dates already have a confirmed booking.', 422, 'validation_error', ['dates' => ['The selected dates already have a confirmed booking.']]);
        }

        if ($data['status'] === 'clear') {
            DB::table('artist_availabilities')->where('user_id', $artist->id)->whereIn('day', $dates)->delete();
        } else {
            $now = now();
            DB::table('artist_availabilities')->upsert(
                array_map(fn ($d) => [
                    'user_id' => $artist->id, 'day' => $d, 'status' => $data['status'], 'note' => $data['note'] ?? null,
                    'created_at' => $now, 'updated_at' => $now,
                ], $dates),
                ['user_id', 'day'],
                ['status', 'note', 'updated_at']
            );
        }

        $n = count($dates);
        $what = ['available' => 'marked as available', 'unavailable' => 'marked as not available', 'clear' => 'cleared'][$data['status']];
        $message = $n.' '.($n === 1 ? 'day' : 'days')." {$what}.";
        if ($skipped) {
            $message .= " {$skipped} booked ".($skipped === 1 ? 'day was' : 'days were').' not changed.';
        }

        return $this->success(['updated' => $n, 'skipped' => $skipped], $message);
    }

    private function artist(Request $request): User
    {
        $user = $request->user();
        abort_unless($user && in_array((int) $user->role_id, OpportunityController::ROLES, true), 403, 'My Calendar is available to Artist / Group accounts only.');

        return $user;
    }
}
