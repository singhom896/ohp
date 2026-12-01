<?php

namespace App\Services;

use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/** An artist's calendar: availability set by the artist + days blocked by confirmed bookings. */
class ArtistCalendarService
{
    /** Availability can be set for today and this many months ahead. */
    public const MONTHS_AHEAD = 12;

    public static function lastDay(): string
    {
        return CarbonImmutable::today()->addMonthsNoOverflow(self::MONTHS_AHEAD)->endOfMonth()->toDateString();
    }

    /** First and last date of "YYYY-MM" (default: this month). @return array{0:string,1:string} */
    public function range(?string $month): array
    {
        $first = $month ? CarbonImmutable::createFromFormat('!Y-m', $month) : CarbonImmutable::today()->startOfMonth();

        return [$first->toDateString(), $first->endOfMonth()->toDateString()];
    }

    /** Days the artist has set: [{date, status, note}]. */
    public function days(int $artistId, string $from, string $to): Collection
    {
        return DB::table('artist_availabilities')->where('user_id', $artistId)->whereBetween('day', [$from, $to])->orderBy('day')
            ->get(['day', 'status', 'note'])
            ->map(fn ($d) => ['date' => substr((string) $d->day, 0, 10), 'status' => $d->status, 'note' => $d->note]);
    }

    /** Confirmed / completed bookings that touch the period, with the dates they cover inside it. */
    public function bookings(int $artistId, string $from, string $to): Collection
    {
        return DB::table('booking_matches as m')->join('booking_requirements as r', 'r.id', '=', 'm.requirement_id')
            ->where('m.artist_id', $artistId)->whereIn('m.booking_status', ['confirmed', 'completed'])
            ->whereDate('r.event_date', '<=', $to)->whereRaw('COALESCE(r.event_end_date, r.event_date)::date >= ?', [$from])
            ->orderBy('r.event_date')
            ->get(['r.id', 'r.title', 'r.event_date', 'r.event_end_date', 'r.event_time', 'r.venue', 'r.city', 'm.booking_status'])
            ->map(function ($b) use ($from, $to) {
                $start = substr((string) $b->event_date, 0, 10);
                $end = substr((string) ($b->event_end_date ?: $b->event_date), 0, 10);
                $dates = [];
                for ($d = CarbonImmutable::parse(max($start, $from)); $d->toDateString() <= min($end, $to); $d = $d->addDay()) {
                    $dates[] = $d->toDateString();
                }

                return [
                    'id' => $b->id, 'title' => $b->title, 'start' => $start, 'end' => $end, 'time' => $b->event_time,
                    'place' => collect([$b->venue, $b->city])->filter()->unique()->implode(', '),
                    'status' => $b->booking_status, 'dates' => $dates,
                ];
            })->values();
    }

    /** Dates covered by confirmed / completed bookings. @return string[] */
    public function bookedDates(int $artistId, string $from, string $to): array
    {
        return $this->bookings($artistId, $from, $to)->pluck('dates')->flatten()->unique()->values()->all();
    }
}
