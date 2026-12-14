<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\Event;
use App\Models\NewsletterNotification as Delivery;
use App\Services\Newsletter\Categories\UpcomingEventsCategory;
use App\Services\NewsletterNotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Throwable;

/**
 * Newsletter -> Upcoming event emails (module /newsletter), as the web console's
 * Newsletter Events page. Eligibility and sending use the same services as the web.
 *
 *   GET  console/newsletter/events?search&page        events with their send status
 *   GET  console/newsletter/events/{id}/history?page  one row per subscriber delivery
 *   POST console/newsletter/events/{id}/send          { mode: pending|all }
 */
class NewsletterEventController extends MobileController
{
    public function __construct(
        private readonly UpcomingEventsCategory $category,
        private readonly NewsletterNotificationService $notifications,
    ) {}

    public function events(Request $request): JsonResponse
    {
        $f = $request->validate(['search' => ['nullable', 'string', 'max:100'], 'page' => ['nullable', 'integer', 'min:1']]);
        $search = trim((string) ($f['search'] ?? ''));
        $events = Event::query()->select(['id', 'title', 'venue', 'city', 'event_date', 'event_end_date'])
            ->where('is_active', 1)->where('is_deleted', 0)
            ->when($search !== '', fn ($q) => $q->where('title', 'ilike', '%'.$search.'%'))
            ->orderByRaw('CASE WHEN event_date >= ? THEN 0 ELSE 1 END', [now()])
            ->orderByRaw('CASE WHEN event_date >= ? THEN event_date END ASC', [now()])
            ->orderByDesc('event_date')
            ->paginate($this->perPage($request), ['*'], 'page', (int) ($f['page'] ?? 1));

        $ids = collect($events->items())->pluck('id')->all();
        $eligible = $this->notifications->eligibleSubscribers($this->category);
        $eligibleCount = (clone $eligible)->count();
        $stats = Delivery::forCategory($this->category->key())->whereIn('reference_id', $ids)->groupBy('reference_id')
            ->select('reference_id')
            ->selectRaw("SUM(CASE WHEN status = 'sent' THEN 1 ELSE 0 END) as sent_count")
            ->selectRaw("SUM(CASE WHEN status = 'failed' THEN 1 ELSE 0 END) as failed_count")
            ->selectRaw("SUM(CASE WHEN status IN ('pending', 'sending') THEN 1 ELSE 0 END) as in_progress_count")
            ->selectRaw('MAX(sent_at) as last_sent_at')
            ->get()->keyBy('reference_id');
        $notified = Delivery::forCategory($this->category->key())->whereIn('reference_id', $ids)->where('status', Delivery::STATUS_SENT)
            ->whereIn('newsletter_subscriber_id', (clone $eligible)->select('id'))
            ->groupBy('reference_id')->selectRaw('reference_id, COUNT(*) as total')->pluck('total', 'reference_id');

        return $this->ok([
            'items' => collect($events->items())->map(function (Event $e) use ($stats, $notified, $eligibleCount) {
                $st = $stats->get($e->id);
                $sent = (int) ($st->sent_count ?? 0);
                $failed = (int) ($st->failed_count ?? 0);
                $busy = (int) ($st->in_progress_count ?? 0);
                $upcoming = $this->category->isUpcoming($e);

                return [
                    'id' => (int) $e->id, 'title' => $e->title, 'venue' => $e->venue, 'city' => $e->city,
                    'event_date' => $e->event_date ? substr((string) $e->event_date, 0, 10) : null,
                    'upcoming' => $upcoming, 'sent' => $sent, 'failed' => $failed,
                    'awaiting' => $upcoming ? max(0, $eligibleCount - (int) ($notified[$e->id] ?? 0)) : 0,
                    'last_sent_at' => $this->iso($st->last_sent_at ?? null),
                    'status' => match (true) {
                        $busy > 0 => 'Sending', $failed > 0 && $sent > 0 => 'Partially sent', $failed > 0 => 'Failed',
                        $sent > 0 => 'Sent', default => 'Not sent',
                    },
                ];
            })->values(),
            'meta' => $this->meta($events),
            'eligible' => $eligibleCount,
            'can_send' => $this->can('/newsletter', 'edit'),
        ]);
    }

    public function history(Request $request, int $id): JsonResponse
    {
        $event = Event::select(['id', 'title', 'venue', 'city', 'event_date', 'is_active', 'is_deleted'])->findOrFail($id);
        $base = Delivery::forItem($this->category->key(), $event->id);
        $page = (clone $base)->with('subscriber:id,email')
            ->orderByRaw("CASE status WHEN 'failed' THEN 0 WHEN 'sending' THEN 1 WHEN 'pending' THEN 2 ELSE 3 END")
            ->orderByDesc('last_attempt_at')
            ->paginate($this->perPage($request, 25), ['*'], 'page', max(1, $request->integer('page', 1)));

        return $this->ok([
            'event' => ['id' => (int) $event->id, 'title' => $event->title, 'event_date' => substr((string) $event->event_date, 0, 10),
                'published' => $this->category->isPublished($event), 'upcoming' => $this->category->isUpcoming($event)],
            'counts' => (clone $base)->groupBy('status')->selectRaw('status, COUNT(*) as total')->pluck('total', 'status'),
            'items' => collect($page->items())->map(fn (Delivery $d) => [
                'email' => $d->subscriber?->email ?? '(deleted subscriber)', 'status' => $d->status, 'attempts' => (int) $d->attempts,
                'send_count' => (int) $d->send_count, 'last_trigger' => $d->last_trigger,
                'sent_at' => optional($d->sent_at)->toIso8601String(), 'last_attempt_at' => optional($d->last_attempt_at)->toIso8601String(),
                'last_error' => $d->last_error,
            ])->values(),
            'meta' => $this->meta($page),
        ]);
    }

    public function send(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['mode' => ['required', Rule::in([NewsletterNotificationService::MODE_PENDING, NewsletterNotificationService::MODE_ALL])]]);
        $event = Event::query()->where('is_active', 1)->where('is_deleted', 0)->findOrFail($id);
        if (! $this->category->isUpcoming($event)) {
            return $this->fail('This event has already started or passed, so an Upcoming Event email cannot be sent.', 422, 'not_upcoming');
        }
        @set_time_limit(0);
        try {
            $summary = $this->notifications->send($this->category, (int) $event->id, $data['mode'], NewsletterNotificationService::TRIGGER_MANUAL);
        } catch (Throwable $e) {
            Log::error('Newsletter manual send failed (mobile)', ['event_id' => $event->id, 'error' => $e->getMessage()]);

            return $this->fail('Sending failed unexpectedly. Details have been logged.', 500, 'send_failed');
        }
        if ($summary['reason']) {
            return $this->fail($summary['reason'], 422, 'not_sendable');
        }

        return $this->ok(['summary' => $summary], $summary['eligible'] === 0
            ? 'There are no active, verified subscribers opted in to Upcoming Events.'
            : "Sent: {$summary['sent']}, Failed: {$summary['failed']}, Skipped (already notified): {$summary['skipped']}.");
    }
}
