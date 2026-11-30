<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Services\ArtistPerformanceService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Artist Registration Preview -> Call for Performance.
 *
 *   POST  /artists/{id}/performance            schedule, or reschedule the open call
 *   PATCH /artists/{id}/performance/{callId}   { status: completed|cancelled, remarks }
 */
class ArtistPerformanceController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly ArtistPerformanceService $performances) {}

    public function store(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'mode'         => ['required', Rule::in(['physical', 'online'])],
            'date'         => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'time'         => ['required', 'date_format:H:i'],
            'venue'        => ['nullable', 'required_if:mode,physical', 'string', 'max:500'],
            'meeting_link' => ['nullable', 'required_if:mode,online', 'url:https', 'max:2048'],
            'instructions' => ['nullable', 'string', 'max:2000'],
        ], [
            'venue.required_if'        => 'Enter the venue of the performance.',
            'meeting_link.required_if' => 'Enter the online meeting link.',
            'meeting_link.url'         => 'Use a full https:// link.',
            'date.after_or_equal'      => 'Choose a date and time in the future.',
        ]);
        $r = $this->performances->schedule($id, $data);

        return $this->success(null, ($r['rescheduled'] ? 'Performance rescheduled.' : 'Artist called for performance.').$this->informed($r['emailed']));
    }

    public function update(Request $request, int $id, int $callId): JsonResponse
    {
        $data = $request->validate([
            'status'  => ['required', Rule::in(['completed', 'cancelled'])],
            'remarks' => ['nullable', 'required_if:status,cancelled', 'string', 'max:2000'],
        ], ['remarks.required_if' => 'Please enter the reason; it is shown to the artist.']);
        $emailed = $this->performances->close($id, $callId, $data['status'], trim((string) ($data['remarks'] ?? '')) ?: null);

        return $this->success(null, $data['status'] === 'completed'
            ? 'Performance marked as completed. You can now decide on the registration.'
            : 'Performance cancelled.'.$this->informed($emailed));
    }

    private function informed(bool $emailed): string
    {
        return $emailed ? ' The artist has been informed by email.' : ' The artist was notified on the portal, but the email could not be sent.';
    }
}
