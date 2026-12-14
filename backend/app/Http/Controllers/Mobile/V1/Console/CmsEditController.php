<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\Banner;
use App\Models\Content;
use App\Models\Document;
use App\Models\Gallery;
use App\Models\MenuItem;
use App\Models\Minister;
use App\Models\Testimonial;
use App\Models\Video;
use App\Traits\UploadAssetTrait;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Create / edit / delete website content from the app (mobile API only).
 *
 *   GET    console/cms/{resource}/options      lists the form needs (menus, types)
 *   GET    console/cms/{resource}/{id}         one record, form values
 *   POST   console/cms/{resource}              create   (multipart)
 *   POST   console/cms/{resource}/{id}         update   (multipart)
 *   DELETE console/cms/{resource}/{id}
 *
 * resource: banners, content, documents, gallery, videos, testimonials, ministers.
 * Each checks the role's permission on its own web module (AdminController::CMS),
 * applies the same field rules as the website console and stores files with the
 * shared App\Traits\UploadAssetTrait, so the website shows what is saved here.
 */
class CmsEditController extends MobileController
{
    use UploadAssetTrait;

    public function options(string $resource): JsonResponse
    {
        $this->authorise($resource, 'view');

        return $this->ok(match ($resource) {
            'documents' => [
                'menus' => MenuItem::query()->where('type', 3)->where('active', 1)->orderBy('title')->get(['id', 'title as name']),
                'document_types' => [['id' => 1, 'name' => 'PDF file'], ['id' => 2, 'name' => 'Link (URL)']],
            ],
            'content' => [
                'menus' => MenuItem::query()->where('type', 2)->where('active', 1)->orderBy('title')->get(['id', 'title as name']),
            ],
            'videos' => ['video_types' => [['id' => 1, 'name' => 'YouTube'], ['id' => 2, 'name' => 'MP4 file']]],
            default => [],
        });
    }

    public function show(string $resource, int $id): JsonResponse
    {
        $this->authorise($resource, 'view');
        $m = $this->find($resource, $id);
        $file = $m->assets_id ? DB::table('assets')->where('id', $m->assets_id)->value('url') : null;

        return $this->ok(['item' => match ($resource) {
            'banners' => ['title' => $m->title, 'ordering' => (int) $m->priority_ordering],
            'ministers' => ['title' => $m->name, 'designation' => $m->designation, 'ordering' => (int) $m->priority_ordering],
            'content' => ['title' => $m->title, 'menu' => (int) $m->menu_id, 'body' => (string) $m->content, 'slug' => $m->slug],
            'documents' => ['title' => $m->title, 'description' => $m->description, 'menu' => (int) $m->parent_menu_id,
                'document_type' => (int) $m->document_type, 'document_url' => $m->document_url,
                'publish_start_date' => $this->localDateTime($m->publish_start_date), 'publish_end_date' => $this->localDateTime($m->publish_end_date)],
            'gallery' => ['title' => $m->title, 'location' => $m->location, 'video_url' => $m->video_url, 'type' => $m->type,
                'date' => $m->date ? substr((string) $m->date, 0, 10) : null, 'sortorder' => (int) $m->sortorder],
            'videos' => ['title' => $m->title, 'video_type' => (int) $m->video_type,
                'video_url' => (int) $m->video_type === 1 && $m->video_url ? 'https://www.youtube.com/watch?v='.$m->video_url : null,
                'date' => $m->date ? substr((string) $m->date, 0, 10) : null, 'sortorder' => (int) $m->sortorder],
            'testimonials' => ['name' => $m->name, 'age' => $m->age, 'address' => $m->address, 'testimonial' => $m->testimonial, 'sortorder' => (int) $m->sortorder],
        } + [
            'id' => (int) $m->id,
            'status' => (int) ($resource === 'content' ? $m->is_active : $m->active) === 1,
            'file_url' => $file ? $this->fileUrl($file) : null,
        ]]);
    }

    public function store(Request $request, string $resource): JsonResponse
    {
        $this->authorise($resource, 'create');

        return $this->save($request, $resource, null);
    }

    public function update(Request $request, string $resource, int $id): JsonResponse
    {
        $this->authorise($resource, 'edit');

        return $this->save($request, $resource, $this->find($resource, $id));
    }

    public function destroy(Request $request, string $resource, int $id): JsonResponse
    {
        $this->authorise($resource, 'delete');
        if ($resource === 'content') {
            return $this->fail('Content pages are unpublished, not deleted. Switch the page off instead.', 422, 'not_supported');
        }
        $m = $this->find($resource, $id);
        if ($m->assets_id) {
            $this->deleteAssetById($m->assets_id);
        }
        if (in_array($resource, ['gallery', 'videos'], true)) {
            // These two keep a soft-deleted record, like the website console.
            $m->forceFill(['is_deleted' => 1, 'deleted_by' => $request->user()->id, 'deleted_at' => now()])->save();
        } else {
            $m->delete();
        }

        return $this->ok(null, 'Deleted.');
    }

    // ---------------------------------------------------------------------

    private function save(Request $request, string $resource, ?Model $m): JsonResponse
    {
        $uid = $request->user()->id;
        $creating = ! $m;

        switch ($resource) {
            case 'banners':
                $d = $request->validate([
                    'title' => ['nullable', 'string', 'max:150', 'regex:/^[A-Za-z0-9\s]+$/'],
                    'file' => [$m ? 'nullable' : 'required', 'image', 'mimes:jpg,jpeg,png', 'max:5120'],
                    'ordering' => ['required', 'integer', 'between:0,100000'],
                    'status' => ['required', 'boolean'],
                ], ['title.regex' => 'The banner title can contain letters, numbers and spaces only.', 'file.required' => 'Please choose the banner image.']);
                $m ??= new Banner(['created_by' => $uid]);
                $m->title = trim($d['title'] ?? '') ?: null;
                $m->active = (int) $d['status'];
                $this->storeFile($request, $m, 'file', 'images/banners');
                DB::transaction(function () use ($m, $d) {
                    $this->shiftBanners((int) $d['ordering'], $m->id);
                    $m->priority_ordering = (int) $d['ordering'];
                    $m->save();
                });
                break;

            case 'ministers':
                $d = $request->validate([
                    'title' => ['required', 'string', 'max:150', 'regex:/^[A-Za-z\s.]+$/'],
                    'designation' => ['nullable', 'string', 'max:255'],
                    'file' => [$m ? 'nullable' : 'required', 'image', 'mimes:jpg,jpeg,png', 'max:5120'],
                    'ordering' => ['required', 'integer', Rule::unique('ministers', 'priority_ordering')->ignore($m?->id)],
                    'status' => ['required', 'boolean'],
                ], ['title.regex' => 'The name can contain letters, dots and spaces only.', 'ordering.unique' => 'Another minister already has this order.']);
                $m ??= new Minister(['created_by' => $uid]);
                $m->name = trim($d['title']);
                $m->forceFill(['designation' => $d['designation'] ?? null]);
                $m->priority_ordering = (int) $d['ordering'];
                $m->active = (int) $d['status'];
                $this->storeFile($request, $m, 'file', 'images/ministers');
                $m->save();
                break;

            case 'content':
                $menuIds = MenuItem::query()->where('active', 1)->where('type', 2)->pluck('id')->all();
                $d = $request->validate([
                    'title' => ['required', 'string', 'max:255'],
                    'menu' => ['required', 'integer', Rule::in($menuIds), Rule::unique('contents', 'menu_id')->ignore($m?->id)],
                    'body' => ['required', 'string', 'max:200000'],
                    'status' => ['required', 'boolean'],
                ], ['menu.in' => 'Please choose a valid menu.', 'menu.unique' => 'This menu already has a content page.', 'body.required' => 'Please enter the page content.']);
                $menu = MenuItem::query()->findOrFail($d['menu']);
                $values = [
                    'menu_id' => $menu->id,
                    'slug' => $menu->url ? basename(trim($menu->url, '/')) : null,
                    'title' => trim($d['title']),
                    'content' => $this->safeHtml($d['body']),
                    'is_active' => (int) $d['status'],
                ];
                $m ? $m->update($values) : $m = Content::query()->create($values + ['created_by' => $uid]);
                break;

            case 'documents':
                $type = (int) $request->input('document_type');
                $rules = [
                    'title' => ['required', 'string', 'max:255', 'regex:/^[A-Za-z0-9\s.\-_]+$/'],
                    'description' => ['nullable', 'string', 'max:2000'],
                    'menu' => ['required', 'integer', Rule::exists('menu_items', 'id')->where('type', 3)->where('active', 1)],
                    'document_type' => ['required', 'integer', 'in:1,2'],
                    'publish_start_date' => ['required', 'date_format:Y-m-d\TH:i'],
                    'publish_end_date' => ['required', 'date_format:Y-m-d\TH:i', 'after_or_equal:publish_start_date'],
                    'status' => ['required', 'boolean'],
                ];
                if ($type === 1) {
                    $rules['file'] = [(! $m || ! $m->assets_id) ? 'required' : 'nullable', 'file', 'mimes:pdf', 'max:10240'];
                } else {
                    $rules['document_url'] = ['required', 'url:http,https', 'max:555'];
                }
                $d = $request->validate($rules, [
                    'title.regex' => 'The title can contain letters, numbers, spaces, dots, hyphens and underscores only.',
                    'menu.exists' => 'Please choose a valid menu.',
                    'file.required' => 'Please choose the PDF document.',
                    'file.mimes' => 'Only PDF files are allowed.',
                    'publish_end_date.after_or_equal' => 'The end date must be on or after the start date.',
                ]);
                $oldAsset = $m?->assets_id;
                $m ??= new Document(['created_by' => $uid]);
                if (! $creating) {
                    $m->updated_by = $uid;
                }
                $m->fill([
                    'title' => trim($d['title']),
                    'description' => $d['description'] ?? null,
                    'parent_menu_id' => (int) $d['menu'],
                    'document_type' => $type,
                    'publish_start_date' => $d['publish_start_date'],
                    'publish_end_date' => $d['publish_end_date'],
                    'active' => (bool) $d['status'],
                ]);
                if ($type === 1) {
                    $m->document_url = null;
                    $this->storeFile($request, $m, 'file', 'documents');
                } else {
                    $m->document_url = trim($d['document_url']);
                    $m->assets_id = null;
                }
                $m->save();
                if ($type === 2 && $oldAsset) {
                    $this->deleteAssetById($oldAsset);
                }
                break;

            case 'gallery':
                $d = $request->validate([
                    'title' => ['required', 'string', 'min:3', 'max:255'],
                    'location' => ['nullable', 'string', 'max:150'],
                    'video_url' => ['nullable', 'url:http,https', 'max:500'],
                    'type' => ['nullable', 'string', 'max:50'],
                    'date' => ['nullable', 'date'],
                    'sortorder' => ['required', 'integer', 'min:0'],
                    'status' => ['required', 'boolean'],
                    'image' => [$m ? 'nullable' : 'required', 'image', 'mimes:jpg,jpeg,png', 'max:2048'],
                ], ['image.required' => 'Please choose the photo.', 'image.max' => 'The photo must not be larger than 2 MB.']);
                $m ??= new Gallery(['created_by' => $uid, 'is_deleted' => 0]);
                if (! $creating) {
                    $m->updated_by = $uid;
                }
                $this->storeFile($request, $m, 'image', 'gallery');
                $m->fill([
                    'title' => $d['title'], 'location' => $d['location'] ?? null, 'video_url' => $d['video_url'] ?? null,
                    'type' => $d['type'] ?? null, 'date' => $d['date'] ?? null, 'sortorder' => $d['sortorder'], 'active' => (bool) $d['status'],
                ])->save();
                break;

            case 'videos':
                $type = (int) $request->input('video_type');
                $d = $request->validate([
                    'title' => ['required', 'string', 'min:3', 'max:255'],
                    'video_type' => ['required', 'in:1,2'],
                    'video_url' => ['nullable', 'url', 'max:500', 'required_if:video_type,1'],
                    'video' => [($type === 2 && (! $m || ! $m->assets_id)) ? 'required' : 'nullable', 'file', 'mimes:mp4', 'max:10240'],
                    'date' => ['nullable', 'date'],
                    'sortorder' => ['required', 'integer', 'min:0'],
                    'status' => ['required', 'boolean'],
                ], ['video_url.required_if' => 'Please enter the YouTube link.', 'video.required' => 'Please choose the MP4 video.', 'video.mimes' => 'Only MP4 videos are allowed.']);
                $youtube = null;
                if ($type === 1) {
                    $youtube = $this->youtubeId((string) $d['video_url']);
                    if (! $youtube) {
                        return $this->fail('Please enter a valid YouTube link.', 422, 'validation_error', ['video_url' => ['Please enter a valid YouTube link.']]);
                    }
                }
                if ($request->hasFile('video') && preg_match('/<script\b[^>]*>|javascript:/i', (string) file_get_contents($request->file('video')->getRealPath()))) {
                    return $this->fail('Invalid video file.', 422, 'validation_error', ['video' => ['Invalid video file.']]);
                }
                $m ??= new Video(['created_by' => $uid, 'is_deleted' => 0]);
                if (! $creating) {
                    $m->updated_by = $uid;
                }
                if ($type === 2) {
                    $this->storeFile($request, $m, 'video', 'videos');
                } elseif ($m->assets_id) {
                    $this->deleteAssetById($m->assets_id);
                    $m->assets_id = null;
                }
                $m->forceFill([
                    'title' => $d['title'], 'video_type' => $type, 'video_url' => $youtube,
                    'date' => $d['date'] ?? null, 'sortorder' => $d['sortorder'], 'active' => (bool) $d['status'],
                ])->save();
                break;

            case 'testimonials':
                $d = $request->validate([
                    'name' => ['required', 'string', 'min:3', 'max:150', 'regex:/^[A-Za-z ]+$/'],
                    'age' => ['nullable', 'integer', 'min:1', 'max:99'],
                    'address' => ['nullable', 'string', 'max:250'],
                    'testimonial' => ['required', 'string', 'max:1000'],
                    'sortorder' => ['required', 'integer', 'min:0'],
                    'status' => ['required', 'boolean'],
                    'photo' => [$m ? 'nullable' : 'required', 'image', 'mimes:jpg,jpeg,png', 'max:2048', 'dimensions:max_width=400,max_height=400'],
                ], ['name.regex' => 'The name can contain letters and spaces only.', 'photo.required' => 'Please choose the photo.',
                    'photo.dimensions' => 'The photo must not be larger than 400 × 400 pixels.']);
                $m ??= new Testimonial(['created_by' => $uid]);
                if (! $creating) {
                    $m->updated_by = $uid;
                }
                $this->storeFile($request, $m, 'photo', 'testimonial');
                $m->fill([
                    'name' => $d['name'], 'age' => $d['age'] ?? null, 'address' => $d['address'] ?? null,
                    'testimonial' => $d['testimonial'], 'sortorder' => $d['sortorder'], 'active' => (bool) $d['status'],
                ])->save();
                break;
        }

        return $this->ok(['id' => (int) $m->id], $creating ? 'Saved.' : 'Updated.', $creating ? 201 : 200);
    }

    private function authorise(string $resource, string $action): void
    {
        abort_unless(isset(AdminController::CMS[$resource]), 404, 'Unknown content type.');
        $module = AdminController::CMS[$resource][1];
        abort_unless($this->can($module, $action), 403, "You do not have permission to {$action} this content.");
    }

    private function find(string $resource, int $id): Model
    {
        $model = match ($resource) {
            'banners' => Banner::class, 'ministers' => Minister::class, 'content' => Content::class, 'documents' => Document::class,
            'gallery' => Gallery::class, 'videos' => Video::class, 'testimonials' => Testimonial::class,
        };
        $m = $model::query()->when(in_array($resource, ['gallery', 'videos'], true), fn ($q) => $q->where('is_deleted', 0))->find($id);
        abort_unless($m, 404, 'Record not found.');

        return $m;
    }

    private function storeFile(Request $request, Model $m, string $field, string $folder): void
    {
        if ($request->hasFile($field)) {
            $m->assets_id = $m->assets_id
                ? $this->updateAssetInPublic($request->file($field), $m->assets_id, $folder)
                : $this->uploadAssetToPublic($request->file($field), $folder);
        }
    }

    /** Frees a banner position: the banner holding it moves down until a gap. */
    private function shiftBanners(int $position, ?int $exceptId): void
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
        foreach (array_reverse($moves, true) as $id => $order) {
            Banner::query()->whereKey($id)->update(['priority_ordering' => $order]);
        }
    }

    /** Removes scripts, event handlers and javascript: links from page HTML. */
    private function safeHtml(string $html): string
    {
        $html = (string) preg_replace('#<(script|style|iframe|object|embed)\b[^>]*>.*?</\1>#is', '', $html);
        $html = (string) preg_replace('#<(script|iframe|object|embed)\b[^>]*/?>#i', '', $html);
        $html = (string) preg_replace('/\son\w+\s*=\s*("[^"]*"|\'[^\']*\'|[^\s>]+)/i', '', $html);

        return (string) preg_replace('/(href|src)\s*=\s*(["\']?)\s*javascript:[^"\'>\s]*\2/i', '$1="#"', $html);
    }

    private function youtubeId(string $value): ?string
    {
        $value = trim($value);
        if (preg_match('/^[A-Za-z0-9_-]{11}$/', $value)) {
            return $value;
        }

        return preg_match('~(?:youtu\.be/|v=|embed/|shorts/)([A-Za-z0-9_-]{11})~', $value, $m) ? $m[1] : null;
    }

    private function localDateTime(mixed $v): ?string
    {
        return $v ? \Illuminate\Support\Carbon::parse($v)->format('Y-m-d\TH:i') : null;
    }
}
