<?php

namespace App\Http\Controllers\Mobile\V1\Common;

use App\Http\Controllers\Mobile\V1\MobileController;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/** In-app notifications of the signed-in user (user_notifications). */
class NotificationController extends MobileController
{
    public function index(Request $request): JsonResponse
    {
        $userId = $request->user()->id;
        $page = DB::table('user_notifications')->where('user_id', $userId)
            ->when($request->boolean('unread'), fn ($q) => $q->whereNull('read_at'))
            ->orderByDesc('id')
            ->paginate($this->perPage($request), ['id', 'title', 'body', 'url', 'read_at', 'created_at'], 'page', max(1, $request->integer('page', 1)));

        return $this->ok([
            'items' => collect($page->items())->map(fn ($n) => [
                'id' => (int) $n->id,
                'title' => $n->title,
                'body' => $n->body,
                'url' => $n->url,
                'read' => $n->read_at !== null,
                'created_at' => $this->iso($n->created_at),
            ])->values(),
            'meta' => $this->meta($page),
            'unread' => $this->unread($userId),
        ]);
    }

    public function count(Request $request): JsonResponse
    {
        return $this->ok(['unread' => $this->unread($request->user()->id)]);
    }

    public function read(Request $request, int $id): JsonResponse
    {
        $userId = $request->user()->id;
        DB::table('user_notifications')->where('user_id', $userId)->where('id', $id)->whereNull('read_at')->update(['read_at' => now()]);

        return $this->ok(['unread' => $this->unread($userId)]);
    }

    public function readAll(Request $request): JsonResponse
    {
        DB::table('user_notifications')->where('user_id', $request->user()->id)->whereNull('read_at')->update(['read_at' => now()]);

        return $this->ok(['unread' => 0], 'All notifications marked as read.');
    }

    private function unread(int $userId): int
    {
        return DB::table('user_notifications')->where('user_id', $userId)->whereNull('read_at')->count();
    }
}
