<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\Console\Concerns\ConsoleAccess;
use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\Event;
use App\Models\EventMedia;
use App\Traits\UploadAssetTrait;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Validation\Rule;

/**
 * Event Management (module /event). ZCC officials manage the events of their
 * country (same scope as the web).
 *
 *   GET    console/events ; console/events/options ; console/events/{id}
 *   POST   console/events ; POST console/events/{id}
 *   PATCH  console/events/{id}/status ; DELETE console/events/{id}
 *   POST   console/events/{id}/media     photo (image) | youtube (url)
 *   DELETE console/events/media/{mediaId}
 */
class EventController extends MobileController
{
    use ConsoleAccess, UploadAssetTrait;

    private const MEDIA_LIMITS = ['photo' => 50, 'video' => 6, 'youtube' => 6];

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'when' => ['nullable', Rule::in(['upcoming', 'past', 'all'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);
        $when = $f['when'] ?? 'all';
        $page = $this->query()
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w->where('title', 'ilike', "%{$s}%")->orWhere('city', 'ilike', "%{$s}%")))
            ->when($when === 'upcoming', fn ($q) => $q->where('event_date', '>=', now()->startOfDay()))
            ->when($when === 'past', fn ($q) => $q->where('event_date', '<', now()->startOfDay()))
            ->orderBy('event_date', $when === 'upcoming' ? 'asc' : 'desc')
            ->paginate($this->perPage($request), ['*'], 'page', (int) ($f['page'] ?? 1));

        return $this->ok([
            'items' => collect($page->items())->map(fn (Event $e) => $this->present($e))->values(),
            'meta' => $this->meta($page),
            'can_create' => $this->can('/event', 'create'),
            'can_edit' => $this->can('/event', 'edit'),
            'can_delete' => $this->can('/event', 'delete'),
        ]);
    }

    public function options(): JsonResponse
    {
        $country = $this->isZcc() ? $this->scopedCountry() : null;

        return $this->ok([
            'countries' => DB::table('countries')->where('status', 1)->when($country, fn ($q) => $q->where('id', $country))
                ->orderBy('name')->get(['id', 'name']),
            'country_locked' => $country !== null,
            'default_country_id' => $country ?? 104,
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $e = $this->query()->with(['media.asset'])->findOrFail($id);

        return $this->ok([
            'item' => $this->present($e) + [
                'event_description' => $e->event_description,
                'address' => $e->address,
                'pincode' => $e->pincode,
                'mobile' => $e->mobile,
                'other_mobile' => $e->other_mobile,
                'email' => $e->email,
                'country_id' => $e->country_id,
            ],
            'media' => $e->media->map(fn (EventMedia $m) => [
                'id' => $m->id,
                'media_type' => $m->media_type,
                'caption' => $m->caption,
                'status' => (int) $m->is_active,
                'url' => $m->media_type === 'youtube' ? 'https://www.youtube.com/watch?v='.$m->video_url : $this->fileUrl($m->asset?->url),
            ])->values(),
            'media_limits' => self::MEDIA_LIMITS,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $event = $this->query()->findOrFail($id);
        abort_if($this->hasEnded($event), 422, 'This event has ended and can no longer be edited.');

        return $this->save($request, $event);
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'in:0,1']]);
        $event = $this->query()->findOrFail($id);
        $event->forceFill(['is_active' => (int) $data['status'], 'updated_by' => Auth::id()])->save();

        return $this->ok(['status' => (int) $data['status']], (int) $data['status'] ? 'Event published.' : 'Event unpublished.');
    }

    public function destroy(int $id): JsonResponse
    {
        $event = $this->query()->findOrFail($id);
        $event->forceFill(['is_deleted' => 1, 'deleted_by' => Auth::id(), 'deleted_at' => now(), 'updated_by' => Auth::id()])->save();

        return $this->ok(null, 'Event deleted successfully.');
    }

    public function uploadMedia(Request $request, int $id): JsonResponse
    {
        $event = $this->query()->findOrFail($id);
        $data = $request->validate([
            'media_type' => ['required', Rule::in(['photo', 'youtube'])],
            'caption' => ['required', 'string', 'min:3', 'max:250'],
            'photos' => ['nullable', 'array', 'max:10'],
            'photos.*' => ['image', 'mimes:jpg,jpeg,png', 'max:2048'],
            'youtube_url' => ['nullable', 'required_if:media_type,youtube', 'url', 'max:500'],
        ]);
        $type = $data['media_type'];
        $existing = EventMedia::where('event_id', $event->id)->where('media_type', $type)->count();
        $limit = self::MEDIA_LIMITS[$type];

        if ($type === 'youtube') {
            $videoId = $this->youtubeId((string) $data['youtube_url']);
            abort_unless($videoId, 422, 'Please enter a valid YouTube URL.');
            abort_if($existing >= $limit, 422, "Maximum {$limit} YouTube videos are allowed for one event.");
            EventMedia::create(['event_id' => $event->id, 'media_type' => 'youtube', 'video_url' => $videoId,
                'caption' => trim($data['caption']), 'is_active' => 1, 'created_by' => Auth::id()]);

            return $this->ok(null, 'Video added.', 201);
        }

        $files = $request->file('photos', []);
        abort_if(count($files) < 1, 422, 'Please select at least one photo.');
        abort_if($existing + count($files) > $limit, 422, "Maximum {$limit} photos are allowed for one event.");
        DB::transaction(function () use ($files, $event, $data) {
            foreach ($files as $file) {
                EventMedia::create(['event_id' => $event->id, 'assets_id' => $this->uploadAssetToPublic($file, 'events'),
                    'media_type' => 'photo', 'caption' => trim($data['caption']), 'is_active' => 1, 'created_by' => Auth::id()]);
            }
        });

        return $this->ok(null, 'Photos uploaded.', 201);
    }

    public function deleteMedia(int $mediaId): JsonResponse
    {
        $media = EventMedia::query()->findOrFail($mediaId);
        $this->query()->findOrFail($media->event_id);
        $media->load('asset');
        DB::transaction(function () use ($media) {
            if ($media->asset) {
                $path = public_path($media->asset->url);
                if (File::exists($path)) {
                    File::delete($path);
                }
                $media->asset->delete();
            }
            $media->delete();
        });

        return $this->ok(null, 'Media deleted.');
    }

    // ---------------------------------------------------------------------

    private function save(Request $request, ?Event $event): JsonResponse
    {
        $locked = $this->isZcc() ? $this->scopedCountry() : null;
        $countryId = $locked ?? $request->integer('country_id');
        $data = $request->validate([
            'country_id' => [$locked ? 'nullable' : 'required', 'integer'],
            'title' => ['required', 'string', 'max:255'],
            'venue' => ['required', 'string', 'max:255'],
            'event_date' => ['required', 'date_format:Y-m-d'],
            'event_time' => ['required', 'date_format:H:i'],
            'event_end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:event_date'],
            'event_end_time' => ['required', 'date_format:H:i'],
            'organised_by' => ['required', 'string', 'max:150'],
            'mobile' => ['nullable', 'string', 'max:20'],
            'other_mobile' => ['nullable', 'string', 'max:20'],
            'email' => ['nullable', 'email', 'max:150'],
            'city' => ['required', 'string', 'max:255'],
            'pincode' => ['nullable', 'string', 'max:55'],
            'address' => ['nullable', 'string', 'max:255'],
            'event_description' => ['required', 'string'],
            'status' => ['nullable', 'in:0,1'],
        ], [
            'event_end_date.after_or_equal' => 'Event end date must be on or after the start date.',
            'city.required' => 'Please enter City / Town.',
            'event_time.required' => 'Please select the event start time.',
            'event_end_time.required' => 'Please select the event end time.',
        ]);

        if ("{$data['event_end_date']} {$data['event_end_time']}" <= "{$data['event_date']} {$data['event_time']}") {
            return $this->fail('Event end date and time must be later than the start.', 422, 'validation_error', [
                'event_end_time' => ['Event end date and time must be later than the event start date and time.'],
            ]);
        }
        if (! DB::table('countries')->where('id', $countryId)->where('status', 1)->exists()) {
            return $this->fail('Please select a valid active country.', 422, 'validation_error', ['country_id' => ['Please select a valid active country.']]);
        }

        $values = [
            'country_id' => $countryId,
            'title' => $data['title'],
            'venue' => $data['venue'],
            'city' => trim($data['city']),
            'event_description' => $data['event_description'],
            'event_date' => "{$data['event_date']} {$data['event_time']}:00",
            'event_time' => $data['event_time'],
            'event_end_date' => $data['event_end_date'],
            'event_end_time' => $data['event_end_time'],
            'organised_by' => $data['organised_by'],
            'mobile' => $data['mobile'] ?? null,
            'other_mobile' => $data['other_mobile'] ?? null,
            'email' => $data['email'] ?? null,
            'address' => $data['address'] ?? '', // optional, but the column is NOT NULL (as the web)
            'pincode' => $data['pincode'] ?? null,
            'is_active' => isset($data['status']) ? (int) $data['status'] : ($event ? (int) $event->is_active : 1),
            'updated_by' => Auth::id(),
        ];

        if ($event) {
            $event->update($values);

            return $this->ok(['id' => $event->id], 'Event updated successfully.');
        }
        $event = Event::create($values + ['lang_id' => 1, 'created_by' => Auth::id(), 'is_deleted' => 0]);

        return $this->ok(['id' => $event->id], 'Event created successfully.', 201);
    }

    private function query()
    {
        $country = $this->isZcc() ? $this->scopedCountry() : null;

        return Event::query()->where('is_deleted', 0)->when($country, fn ($q) => $q->where('country_id', $country));
    }

    private function present(Event $e): array
    {
        return [
            'id' => $e->id,
            'title' => $e->title,
            'venue' => $e->venue,
            'city' => $e->city,
            'organised_by' => $e->organised_by,
            'event_date' => $e->event_date ? Carbon::parse($e->event_date)->toDateString() : null,
            'event_time' => $e->event_time ? substr((string) $e->event_time, 0, 5) : null,
            'event_end_date' => $e->event_end_date ? Carbon::parse($e->event_end_date)->toDateString() : null,
            'event_end_time' => $e->event_end_time ? substr((string) $e->event_end_time, 0, 5) : null,
            'status' => (int) $e->is_active,
            'ended' => $this->hasEnded($e),
        ];
    }

    private function hasEnded(Event $event): bool
    {
        if (empty($event->event_end_date) || empty($event->event_end_time)) {
            return false;
        }

        return Carbon::parse(Carbon::parse($event->event_end_date)->toDateString().' '.$event->event_end_time)->lte(now());
    }

    private function youtubeId(string $url): ?string
    {
        $host = strtolower((string) parse_url($url, PHP_URL_HOST));
        $path = trim((string) parse_url($url, PHP_URL_PATH), '/');
        $id = null;
        if (str_contains($host, 'youtu.be')) {
            $id = explode('/', $path)[0] ?? null;
        } elseif (str_contains($host, 'youtube.com')) {
            parse_str((string) parse_url($url, PHP_URL_QUERY), $query);
            $id = $query['v'] ?? (preg_match('~^(embed|shorts|live)/([^/]+)~', $path, $m) ? $m[2] : null);
        }

        return ($id && preg_match('/^[A-Za-z0-9_-]{11}$/', $id)) ? $id : null;
    }
}
