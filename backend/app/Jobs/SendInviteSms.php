<?php

namespace App\Jobs;

use App\Services\BookingService;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * SMS to artists who were sent an engagement request (the email goes through
 * SendBookingNotifications). Not ShouldQueue: dispatched with ->afterResponse().
 */
class SendInviteSms
{
    use Dispatchable;

    /** @param int[] $artistIds */
    public function __construct(public readonly int $requirementId, public readonly array $artistIds) {}

    public function handle(BookingService $bookings): void
    {
        if (function_exists('ignore_user_abort')) {
            ignore_user_abort(true);
        }

        try {
            $bookings->smsInvited($this->requirementId, $this->artistIds);
        } catch (Throwable $e) {
            Log::error('Engagement request SMS failed', ['requirement_id' => $this->requirementId, 'error' => $e->getMessage()]);
        }
    }
}
