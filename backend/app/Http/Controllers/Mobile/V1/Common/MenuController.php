<?php

namespace App\Http\Controllers\Mobile\V1\Common;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\Module;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * GET menu: the signed-in role's modules and per-module rights, read from the
 * same modules / permissions tables the web uses. The app shows a screen only
 * when its module is viewable here; the server checks again on every call.
 */
class MenuController extends MobileController
{
    public function index(Request $request): JsonResponse
    {
        return $this->ok(self::menuFor($request->user()));
    }

    public static function menuFor(User $user): array
    {
        $rows = DB::table('permissions as p')
            ->join('modules as m', 'm.module_id', '=', 'p.module_id')
            ->where('p.role_id', (int) $user->role_id)
            ->where('m.active', 1)
            ->get(['m.module_id', 'm.page_url', 'p.can_view', 'p.can_create', 'p.can_edit', 'p.can_delete']);

        $permissions = [];
        $viewable = [];
        foreach ($rows as $row) {
            if ((int) $row->can_view === 1) {
                $viewable[] = (int) $row->module_id;
            }
            if (! $row->page_url || $row->page_url === '#') {
                continue;
            }
            $c = $permissions[$row->page_url] ?? ['view' => false, 'create' => false, 'edit' => false, 'delete' => false];
            $permissions[$row->page_url] = [
                'view' => $c['view'] || (int) $row->can_view === 1,
                'create' => $c['create'] || (int) $row->can_create === 1,
                'edit' => $c['edit'] || (int) $row->can_edit === 1,
                'delete' => $c['delete'] || (int) $row->can_delete === 1,
            ];
        }

        $modules = Module::query()->whereNull('parent_id')->where('active', 1)
            ->whereIn('module_id', $viewable)->orderBy('position')
            ->with(['children' => fn ($q) => $q->whereIn('module_id', $viewable)])
            ->get();

        $map = function (Module $m) use (&$map) {
            return [
                'id' => (int) $m->module_id,
                'name' => $m->module_name,
                'url' => $m->page_url,
                'children' => $m->children->map($map)->values()->all(),
            ];
        };

        return [
            'modules' => $modules->map($map)->values()->all(),
            'permissions' => (object) $permissions,
            'is_super_admin' => (int) $user->role_id === 1,
        ];
    }
}
