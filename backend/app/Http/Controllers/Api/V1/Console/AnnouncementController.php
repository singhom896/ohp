<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * "What's New" announcements (module /announcements), shown on the home page.
 *
 * Decentralised: the Ministry / Admin and every Zonal Cultural Centre post their
 * own announcements. A ZCC official (role 8) sees and manages only the
 * announcements of the own centre; they are published under the ZCC's name.
 *
 *   GET    /announcements                 console list
 *   POST   /announcements                 create (multipart: attachment)
 *   GET    /announcements/{id}
 *   POST   /announcements/{id}            update
 *   PATCH  /announcements/{id}/status
 *   DELETE /announcements/{id}
 *   GET    /public/announcements          published, for the home page
 */
class AnnouncementController extends Controller
{
    use ApiResponse, ConsoleScope;

    public function index(): JsonResponse
    {
        $items = $this->scoped()->orderByDesc('a.publish_from')->orderByDesc('a.id')->get()
            ->map(fn ($a) => $this->present($a));

        return $this->success(['items' => $items]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->present($this->find($id))]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, $this->find($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $this->find($id);
        DB::table('announcements')->where('id', $id)->update(['status' => (int) $data['status'], 'updated_by' => Auth::id(), 'updated_at' => now()]);

        return $this->success(['status' => (int) $data['status']], $data['status'] ? 'Announcement published.' : 'Announcement hidden from the website.');
    }

    public function destroy(int $id): JsonResponse
    {
        $a = $this->find($id);
        DB::table('announcements')->where('id', $id)->delete();
        if ($a->attachment) {
            Storage::disk('public_uploads')->delete($a->attachment);
        }

        return $this->success(null, 'Announcement deleted successfully.');
    }

    /** Published announcements for the home page, newest first. */
    public function published(): JsonResponse
    {
        $today = now()->toDateString();
        $items = DB::table('announcements as a')
            ->leftJoin('zonal_cultural_centres as z', 'z.id', '=', 'a.zcc_id')
            ->where('a.status', 1)->whereDate('a.publish_from', '<=', $today)
            ->where(fn ($w) => $w->whereNull('a.publish_to')->orWhereDate('a.publish_to', '>=', $today))
            ->orderByDesc('a.publish_from')->orderByDesc('a.id')->limit(12)
            ->get(['a.id', 'a.title', 'a.body', 'a.link_url', 'a.attachment', 'a.publish_from', 'z.name as zcc_name', 'z.code as zcc_code'])
            ->map(fn ($a) => [
                'id'         => (int) $a->id,
                'title'      => $a->title,
                'body'       => $a->body,
                'link_url'   => $a->link_url,
                'attachment' => $this->uploadUrl($a->attachment),
                'date'       => substr((string) $a->publish_from, 0, 10),
                'posted_by'  => $a->zcc_name ?: 'Ministry of Culture',
                'posted_code'=> $a->zcc_code,
                'is_new'     => now()->subDays(7)->toDateString() <= substr((string) $a->publish_from, 0, 10),
            ]);

        return $this->success(['items' => $items]);
    }

    private function save(Request $request, ?object $existing): JsonResponse
    {
        $data = $request->validate([
            'title'        => ['required', 'string', 'max:255'],
            'body'         => ['nullable', 'string', 'max:2000'],
            'link_url'     => ['nullable', 'url:http,https', 'max:2048'],
            'attachment'   => ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
            'publish_from' => ['required', 'date_format:Y-m-d'],
            'publish_to'   => ['nullable', 'date_format:Y-m-d', 'after_or_equal:publish_from'],
            'status'       => ['required', 'in:0,1'],
        ], [
            'title.required'          => 'Enter the announcement title.',
            'link_url.url'            => 'Enter a full link starting with https://',
            'publish_to.after_or_equal' => 'The end date cannot be before the start date.',
            'attachment.max'          => 'Please upload a file smaller than or equal to 5 MB.',
        ]);

        $row = [
            'title'        => trim($data['title']),
            'body'         => trim((string) ($data['body'] ?? '')) ?: null,
            'link_url'     => $data['link_url'] ?? null,
            'publish_from' => $data['publish_from'],
            'publish_to'   => $data['publish_to'] ?? null,
            'status'       => (int) $data['status'],
            'updated_by'   => Auth::id(),
            'updated_at'   => now(),
        ];
        if ($request->hasFile('attachment')) {
            $row['attachment'] = $request->file('attachment')->store('announcements', 'public_uploads');
        }

        if ($existing) {
            DB::table('announcements')->where('id', $existing->id)->update($row);
            if (isset($row['attachment']) && $existing->attachment) {
                Storage::disk('public_uploads')->delete($existing->attachment);
            }
            $id = (int) $existing->id;
        } else {
            // A ZCC posts under its own name; the Ministry / Admin without a centre.
            $id = (int) DB::table('announcements')->insertGetId($row + [
                'zcc_id' => ZccScope::isZcc() ? ZccScope::zccId() : null,
                'created_by' => Auth::id(), 'created_at' => now(),
            ]);
        }

        return $this->success(['item' => $this->present($this->find($id))],
            $existing ? 'Announcement updated successfully.' : 'Announcement created successfully.', $existing ? 200 : 201);
    }

    /** ZCC officials: only the own centre's announcements. */
    private function scoped()
    {
        return DB::table('announcements as a')
            ->leftJoin('zonal_cultural_centres as z', 'z.id', '=', 'a.zcc_id')
            ->leftJoin('users as u', 'u.id', '=', 'a.created_by')
            ->when(ZccScope::isZcc(), fn ($q) => $q->where('a.zcc_id', ZccScope::zccId() ?? -1))
            ->select(['a.*', 'z.name as zcc_name', 'z.code as zcc_code', 'u.full_name as created_by_name']);
    }

    private function find(int $id): object
    {
        $a = $this->scoped()->where('a.id', $id)->first();
        abort_unless($a, 404, 'Announcement not found.');

        return $a;
    }

    private function present(object $a): array
    {
        return [
            'id'             => (int) $a->id,
            'title'          => $a->title,
            'body'           => $a->body,
            'link_url'       => $a->link_url,
            'attachment_url' => $this->uploadUrl($a->attachment),
            'publish_from'   => substr((string) $a->publish_from, 0, 10),
            'publish_to'     => $a->publish_to ? substr((string) $a->publish_to, 0, 10) : null,
            'status'         => (int) $a->status,
            'posted_by'      => $a->zcc_name ? "{$a->zcc_name} ({$a->zcc_code})" : 'Ministry of Culture',
            'created_by'     => $a->created_by_name,
        ];
    }
}
