<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Models\Banner;
use App\Traits\UploadAssetTrait;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

/** Banners (CMS). Same rules as Backend\BannerController. */
class BannerController extends Controller
{
    use ApiResponse, ConsoleScope, UploadAssetTrait;

    public function index(): JsonResponse
    {
        $items = Banner::with(['asset', 'user.role'])->orderBy('priority_ordering')->get()
            ->map(fn (Banner $b) => $this->present($b));

        return $this->success(['items' => $items]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success(['item' => $this->present(Banner::with('asset')->findOrFail($id))]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, Banner::findOrFail($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $banner = Banner::findOrFail($id);
        $banner->active = (int) $data['status'];
        $banner->save();

        return $this->success(['status' => (int) $banner->active],
            $banner->active ? 'Banner activated successfully.' : 'Banner deactivated successfully.');
    }

    public function destroy(int $id): JsonResponse
    {
        $banner = Banner::findOrFail($id);
        if ($banner->assets_id) {
            $this->deleteAssetById($banner->assets_id);
        }
        $banner->delete();

        return $this->success(null, 'Banner and related assets deleted successfully.');
    }

    /**
     * POST /banners/reorder  { ids: [id, ...] } in the new order -> priority_ordering 1..n.
     * Every banner must be sent, so a stale screen cannot scramble the order.
     */
    public function reorder(Request $request): JsonResponse
    {
        $ids = array_map('intval', $request->validate([
            'ids'   => ['required', 'array'],
            'ids.*' => ['integer', 'distinct'],
        ])['ids']);

        DB::transaction(function () use ($ids) {
            $banners = Banner::query()->lockForUpdate()->get(['id', 'priority_ordering']);
            $existing = $banners->pluck('id')->map(fn ($id) => (int) $id);
            abort_unless(count($ids) === $existing->count() && $existing->diff($ids)->isEmpty(), 409,
                'The banners have changed. Please reload the page and try again.');

            // Two passes, so no two banners share an order at any moment.
            $offset = max(count($ids), (int) $banners->max('priority_ordering'));
            foreach ([$offset, 0] as $base) {
                foreach ($ids as $i => $id) {
                    Banner::whereKey($id)->update(['priority_ordering' => $base + $i + 1]);
                }
            }
        });

        return $this->success(null, 'Banner order saved successfully.');
    }

    private function save(Request $request, ?Banner $banner): JsonResponse
    {
        $data = $request->validate([
            'title'    => ['nullable', 'string', 'regex:/^[A-Za-z0-9\s]+$/'],
            'file'     => [$banner ? 'nullable' : 'required', 'image', 'mimes:jpg,jpeg,png', 'max:5120'],
            'ordering' => ['required', 'integer', 'between:0,100000'],
            'status'   => ['required', 'in:' . implode(',', array_keys(statusoptions()))],
        ], [
            'title.regex'    => 'Banner title can only contain letters, numbers and spaces',
            'file.required'  => 'Please upload a banner image.',
            'file.max'       => 'Please upload a file smaller or equal to 5MB.',
        ]);

        $creating = !$banner;
        $banner ??= new Banner(['created_by' => Auth::id()]);
        $banner->title = trim($data['title'] ?? '') ?: null;
        $banner->priority_ordering = $data['ordering'];
        $banner->active = (int) $data['status'];

        if ($request->hasFile('file')) {
            $banner->assets_id = $banner->assets_id
                ? $this->updateAssetInPublic($request->file('file'), $banner->assets_id, 'images/banners')
                : $this->uploadAssetToPublic($request->file('file'), 'images/banners');
        }
        DB::transaction(function () use ($banner) {
            $this->makeRoom((int) $banner->priority_ordering, $banner->id);
            $banner->save();
        });

        return $this->success(['item' => $this->present($banner->load('asset'))],
            $creating ? 'Banner created successfully' : 'Banner updated successfully!', $creating ? 201 : 200);
    }

    /**
     * Free this position: the banner that holds it moves one place down, and so
     * on until a gap is reached. Banners after the gap keep their order.
     */
    private function makeRoom(int $position, ?int $exceptId): void
    {
        $taken = Banner::query()->where('priority_ordering', '>=', $position)
            ->when($exceptId, fn ($q) => $q->where('id', '!=', $exceptId))
            ->orderBy('priority_ordering')->orderBy('id')->lockForUpdate()->get(['id', 'priority_ordering']);

        $moves = [];
        foreach ($taken as $b) {
            if ((int) $b->priority_ordering > $position) {
                break;
            }
            $moves[$b->id] = ++$position;
        }
        // Last one first, so no two banners share a position at any moment.
        foreach (array_reverse($moves, true) as $id => $order) {
            Banner::whereKey($id)->update(['priority_ordering' => $order]);
        }
    }

    private function present(Banner $b): array
    {
        return [
            'id'         => $b->id,
            'title'      => $b->title,
            'ordering'   => $b->priority_ordering,
            'status'     => (int) $b->active,
            'image_url'  => $this->fileUrl($b->asset?->url),
            'size_mb'    => $b->asset?->size_mb,
            'created_by' => $b->user?->full_name,
            'created_role' => $b->user?->role?->name,
            'created_at' => optional($b->created_at)->toIso8601String(),
        ];
    }
}
