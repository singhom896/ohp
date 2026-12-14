<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\Content;
use App\Models\MenuItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Public website menus (menu_items). Mirrors Backend\MenuController. */
class MenuController extends Controller
{
    use ApiResponse;

    /** Filters: ?parent_id=&status=&page_type=&type= (1 main, 2 footer, 3 both) */
    public function index(Request $request): JsonResponse
    {
        $parent = $request->integer('parent_id') ?: null;

        $items = MenuItem::query()
            ->when($parent, fn ($q) => $q->where('parent_id', $parent), fn ($q) => $q->whereNull('parent_id'))
            ->with(['user.role', 'parent'])
            ->withCount('children')
            ->when($request->filled('status'), fn ($q) => $q->where('active', $request->integer('status')))
            ->when($request->filled('page_type'), fn ($q) => $q->where('type', $request->integer('page_type')))
            ->menuType($request->integer('type') ?: null)
            ->orderBy('order_index')
            ->get()
            ->map(fn (MenuItem $m) => $this->present($m));

        $parentMenu = $parent ? MenuItem::find($parent) : null;

        return $this->success([
            'items'  => $items,
            'parent' => $parentMenu ? ['id' => $parentMenu->id, 'title' => $parentMenu->title] : null,
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $m = MenuItem::findOrFail($id);

        return $this->success(['item' => [
            'id' => $m->id, 'title' => $m->title, 'url' => $m->url, 'parent' => $m->parent_id ? (string) $m->parent_id : '',
            'description' => (string) ($m->description ?? ''), 'icon' => (string) ($m->icon ?? ''),
            'target' => $m->target, 'page_type' => (string) $m->type, 'menu_type' => (string) ($m->menu_type ?? ''),
            'ordering' => $m->order_index, 'status' => (string) (int) $m->active,
        ]]);
    }

    public function options(Request $request): JsonResponse
    {
        $exclude = $request->integer('exclude_id') ?: null;

        return $this->success([
            'parents'     => MenuItem::when($exclude, fn ($q) => $q->where('id', '!=', $exclude))
                ->orderBy('title')->get(['id', 'title']),
            'page_type'   => pagetype(),
            'target_type' => targettype(),
            'menu_type'   => MenuItem::menuTypeOptions(),
            'status'      => statusoptions(),
            'next_order'  => (MenuItem::max('order_index') ?? 0) + 1,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        return $this->save($request, null);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        return $this->save($request, MenuItem::findOrFail($id));
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $menu = MenuItem::with('childrenRecursive')->findOrFail($id);

        abort_if(
            !$data['status'] && $menu->childrenRecursive->contains(fn ($c) => $c->active),
            422,
            'Cannot change status. Please deactivate all child menus first.'
        );

        $menu->active = (bool) $data['status'];
        $menu->save();

        return $this->success(['status' => (int) $menu->active],
            $menu->active ? 'Menu activated successfully.' : 'Menu deactivated successfully.');
    }

    public function destroy(int $id): JsonResponse
    {
        $menu = MenuItem::findOrFail($id);
        abort_if(MenuItem::where('parent_id', $menu->id)->exists(), 422, 'Menu cannot be deleted because it has child menus.');
        $menu->delete();

        return $this->success(null, 'Menu deleted successfully.');
    }

    /** menu => [flag column, order column]. Main Menu: order_index; Footer Menu: its own footer_order. */
    private const MENUS = ['main' => ['is_main', 'order_index'], 'footer' => ['is_footer', 'footer_order']];

    /**
     * GET /menus/tree?menu=main|footer
     * One menu as the public site builds it (top level + one level of children),
     * including inactive items (shown greyed out on the ordering screen).
     * Children whose parent is not in this menu never show on the site, so they
     * are left out here too (they are counted in `hidden`).
     */
    public function tree(Request $request): JsonResponse
    {
        $menu = $request->validate(['menu' => ['nullable', Rule::in(array_keys(self::MENUS))]])['menu'] ?? 'main';
        [$items, $hidden] = $this->menuItems($menu);

        $node = fn (MenuItem $m) => [
            'id' => $m->id, 'title' => $m->title, 'url' => $m->url, 'active' => (bool) $m->active,
            'page_type_label' => $m->page_type_label, 'menu_type_label' => $m->menu_type_label,
        ];
        $children = $items->filter(fn ($m) => ! $this->isTop($m))->groupBy('parent_id');

        return $this->success([
            'menu'   => $menu,
            'items'  => $items->filter(fn ($m) => $this->isTop($m))->values()->map(fn (MenuItem $m) => $node($m) + [
                'children' => ($children->get($m->id) ?? collect())->values()->map($node)->all(),
            ]),
            'hidden' => $hidden,
        ]);
    }

    /**
     * POST /menus/reorder
     * Body: { menu: "main"|"footer", items: [{ id, children: [id, ...] }, ...] }
     * in the new order. Items keep their parent (move a menu under another
     * parent from its Edit form). The whole menu must be sent, exactly as on
     * the server, so a stale screen cannot scramble the order.
     *   Main Menu   -> order_index 1..n (menus not in the Main Menu follow after,
     *                  so the "Order" values stay unique)
     *   Footer Menu -> footer_order 1..n
     */
    public function reorder(Request $request): JsonResponse
    {
        $data = $request->validate([
            'menu'               => ['required', Rule::in(array_keys(self::MENUS))],
            'items'              => ['required', 'array'],
            'items.*.id'         => ['required', 'integer'],
            'items.*.children'   => ['nullable', 'array'],
            'items.*.children.*' => ['integer'],
        ]);
        $menu = $data['menu'];
        [, $orderCol] = self::MENUS[$menu];

        DB::transaction(function () use ($data, $menu, $orderCol) {
            [$items] = $this->menuItems($menu, true);
            $byId = $items->keyBy('id');

            // Flatten: parent, then its children; check it matches the menu on the server.
            $flat = [];
            foreach ($data['items'] as $top) {
                $parent = $byId->get((int) $top['id']);
                abort_unless($parent && $this->isTop($parent), 409, 'The menu has changed. Please reload the page and try again.');
                $flat[] = $parent->id;
                foreach ($top['children'] ?? [] as $childId) {
                    $child = $byId->get((int) $childId);
                    abort_unless($child && (int) $child->parent_id === $parent->id, 409, 'The menu has changed. Please reload the page and try again.');
                    $flat[] = $child->id;
                }
            }
            abort_unless(count($flat) === count(array_unique($flat)) && count($flat) === $items->count(), 409,
                'The menu has changed. Please reload the page and try again.');

            foreach ($flat as $i => $id) {
                MenuItem::whereKey($id)->update([$orderCol => $i + 1]);
            }

            // Main Menu: menus that are not in it continue after it (unique "Order").
            if ($menu === 'main') {
                $n = count($flat);
                MenuItem::whereNotIn('id', $flat)->orderBy('order_index')->orderBy('id')->pluck('id')
                    ->each(function ($id) use (&$n) {
                        MenuItem::whereKey($id)->update(['order_index' => ++$n]);
                    });
            }
        });

        return $this->success(null, $menu === 'main' ? 'Main Menu order saved successfully.' : 'Footer Menu order saved successfully.');
    }

    /** [items of this menu in its order (top level + children whose parent is in it), number of hidden children]. */
    private function menuItems(string $menu, bool $lock = false): array
    {
        [$flag, $orderCol] = self::MENUS[$menu];
        $q = MenuItem::query()->where($flag, 1)
            ->orderByRaw("COALESCE({$orderCol}, 100000 + order_index)")->orderBy('id');
        $rows = ($lock ? $q->lockForUpdate() : $q)->get();
        // Footer Menu: a child whose parent is not in the footer is a link of its own
        // there (as on the website, PublicContentController::menuTree).
        $this->orphansAreTop = $menu === 'footer';
        $this->menuIds = $rows->pluck('id')->map(fn ($id) => (int) $id)->all();
        $tops = $rows->filter(fn ($m) => $this->isTop($m))->pluck('id')->all();
        $kept = $rows->filter(fn ($m) => $this->isTop($m) || in_array((int) $m->parent_id, $tops, true))->values();

        return [$kept, $rows->count() - $kept->count()];
    }

    /** Set by menuItems(): ids in the menu being ordered, and whether its orphaned children are top level. */
    private array $menuIds = [];

    private bool $orphansAreTop = false;

    private function isTop(MenuItem $m): bool
    {
        return ! $m->parent_id // null or 0
            || ($this->orphansAreTop && ! in_array((int) $m->parent_id, $this->menuIds, true));
    }

    private function save(Request $request, ?MenuItem $menu): JsonResponse
    {
        $data = $request->validate([
            // Letters (any script), digits, spaces and common punctuation; no markup characters (< > { } ; \ =).
            'title'     => ['required', 'string', 'max:100', 'regex:/^[\pL\pM\pN\s().,&\'\/:+!?#@%"-]+$/u'],
            // Content pages get /content/{title-slug} (contentUrl), so the URL may be left empty.
            'url'       => ['required_unless:page_type,2', 'nullable', 'string', 'max:255'],
            'parent'    => ['nullable', 'integer', 'exists:menu_items,id'],
            // Header drop-down text for a child menu (Main Menu); both optional.
            'description' => ['nullable', 'string', 'max:120'],
            'icon'        => ['nullable', 'string', 'max:40', 'regex:/^bi-[a-z0-9-]+$/'],
            'target'    => ['required', Rule::in(array_keys(targettype()))],
            'page_type' => ['required', Rule::in(array_keys(pagetype()))],
            'menu_type' => ['required', Rule::in(array_keys(MenuItem::menuTypeOptions()))],
            'ordering'  => ['required', 'integer', Rule::unique('menu_items', 'order_index')->ignore($menu?->id)],
            'status'    => ['required', Rule::in(array_keys(statusoptions()))],
        ], [
            'title.regex'     => 'Title can contain letters, numbers, spaces and ( ) . , & \' - / : + ! ? # @ % " only.',
            'title.max'       => 'Title can be at most 100 characters.',
            'description.max' => 'Description can be at most 120 characters.',
            'icon.regex'      => 'Choose an icon from the list.',
            'ordering.unique' => 'This order position is already used by another menu.',
        ]);

        abort_if($menu && (int) ($data['parent'] ?? 0) === $menu->id, 422, 'A menu cannot be its own parent.');

        $type = (int) $data['menu_type'];
        $url = trim((string) ($data['url'] ?? ''));
        // Page Type "Content": URL is /content/{title-slug}. A content menu kept on a
        // page of its own (e.g. /about-us, /faq) keeps its URL when edited.
        if ((int) $data['page_type'] === 2 && (! $menu || $url === '' || preg_match('#^/?content/#i', $url))) {
            $url = $this->contentUrl($data['title'], $menu?->id);
        }
        $values = [
            'title'       => $data['title'],
            'url'         => $url,
            // Header drop-down: a child menu's line under its title, or the introduction
            // of a top-level menu that has child menus.
            'description' => trim((string) ($data['description'] ?? '')) ?: null,
            'icon'        => ($data['icon'] ?? '') ?: null,
            'target'      => $data['target'],
            'parent_id'   => $data['parent'] ?: null,
            'type'        => $data['page_type'],
            'order_index' => $data['ordering'],
            'active'      => (bool) $data['status'],
            'is_main'     => in_array($type, [1, 3], true),
            'is_footer'   => in_array($type, [2, 3], true),
        ];

        // Newly in the Footer Menu: goes to the end of the footer order.
        if ($values['is_footer'] && (! $menu || ! $menu->is_footer || $menu->footer_order === null)) {
            $values['footer_order'] = (int) MenuItem::where('is_footer', 1)->max('footer_order') + 1;
        }

        if ($menu) {
            $urlChanged = $menu->url !== $values['url'];
            $menu->update($values);
            // The content page of this menu is served at its URL's last part (ContentController).
            if ($urlChanged) {
                Content::where('menu_id', $menu->id)->update(['slug' => basename(trim($values['url'], '/')) ?: null]);
            }
            return $this->success(['id' => $menu->id, 'url' => $menu->url], 'Menu Item updated successfully!');
        }

        $menu = MenuItem::create($values + ['created_by' => Auth::id()]);

        return $this->success(['id' => $menu->id, 'url' => $menu->url], 'Menu Item created successfully!', 201);
    }

    /** /content/{title-slug}, made unique among menu URLs (-2, -3, ...). */
    private function contentUrl(string $title, ?int $exceptId): string
    {
        $base = Str::slug($title) ?: 'page';
        $slug = $base;
        for ($n = 2; MenuItem::where('url', "/content/{$slug}")->when($exceptId, fn ($q) => $q->where('id', '!=', $exceptId))->exists()
            || Content::where('slug', $slug)->when($exceptId, fn ($q) => $q->where('menu_id', '!=', $exceptId))->exists(); $n++) {
            $slug = "{$base}-{$n}";
        }

        return "/content/{$slug}";
    }

    private function present(MenuItem $m): array
    {
        return [
            'id'              => $m->id,
            'title'           => $m->title,
            'url'             => $m->url,
            'target'          => $m->target,
            'parent_id'       => $m->parent_id,
            'parent_title'    => $m->parent?->title,
            'page_type'       => (int) $m->type,
            'page_type_label' => $m->page_type_label,
            'menu_type_label' => $m->menu_type_label,
            'order_index'     => (int) $m->order_index,
            'footer_order'    => $m->footer_order === null ? null : (int) $m->footer_order,
            'status'          => (int) $m->active,
            'children_count'  => (int) ($m->children_count ?? 0),
            'created_by'      => $m->user?->full_name,
        ];
    }
}
