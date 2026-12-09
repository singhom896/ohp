<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Services\ZccTransferService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Artist Management -> ZCC Transfers (App\Services\ZccTransferService).
 *
 *   GET   /zcc-transfers?direction=incoming|outgoing&status=&search=&page=
 *                                       ZCC: requests to / from the own ZCC; Admin: all
 *   POST  /artists/{id}/zcc-transfer    { to_zcc_id, reason }   request a transfer
 *   POST  /zcc-transfers/{id}/accept    { remarks? }            receiving ZCC
 *   POST  /zcc-transfers/{id}/reject    { remarks }             receiving ZCC
 *   POST  /zcc-transfers/{id}/cancel                            requesting ZCC
 */
class ZccTransferController extends Controller
{
    use ApiResponse;

    private const TYPE_LABELS = [5 => 'Individual Artist', 6 => 'Artist Group', 7 => 'Institute / Organization'];

    public function __construct(private readonly ZccTransferService $transfers) {}

    public function index(Request $request): JsonResponse
    {
        $viewer = $request->user();
        $data = $request->validate([
            'direction' => ['nullable', Rule::in(['incoming', 'outgoing'])],
            'status'    => ['nullable', Rule::in(['pending', 'accepted', 'rejected', 'cancelled', 'all'])],
            'search'    => ['nullable', 'string', 'max:100'],
        ]);
        $isZcc = ZccScope::isZcc($viewer);
        $own = $isZcc ? (ZccScope::zccId($viewer) ?? -1) : null;
        $direction = $data['direction'] ?? 'incoming';
        $status = $data['status'] ?? 'pending';

        $base = DB::table('zcc_transfers as t')->join('users as u', 'u.id', '=', 't.user_id')
            ->when($isZcc, fn ($q) => $q->where($direction === 'incoming' ? 't.to_zcc_id' : 't.from_zcc_id', $own))
            ->when(filled($data['search'] ?? null), function ($q) use ($data) {
                $s = '%'.mb_strtolower(trim($data['search'])).'%';
                $q->where(fn ($w) => $w->whereRaw('LOWER(u.full_name) LIKE ?', [$s])->orWhereRaw('LOWER(u.regno) LIKE ?', [$s])->orWhereRaw('LOWER(u.email) LIKE ?', [$s]));
            });

        $counts = (clone $base)->select('t.status', DB::raw('COUNT(*) as n'))->groupBy('t.status')->pluck('n', 't.status');
        $page = (clone $base)->when($status !== 'all', fn ($q) => $q->where('t.status', $status))
            ->orderByRaw("CASE WHEN t.status = 'pending' THEN 0 ELSE 1 END")->orderByDesc('t.id')
            ->select('t.*', 'u.full_name as artist_name', 'u.regno', 'u.email', 'u.role_id', 'u.state as artist_state', 'u.verified_status')
            ->paginate(15);

        $states = DB::table('states')->whereIn('id', collect($page->items())->pluck('artist_state')->filter()->unique())->pluck('StateName', 'id');

        return $this->success([
            'items' => collect($page->items())->map(fn ($t) => $this->transfers->present($t, $viewer) + [
                'artist_name'     => $t->artist_name,
                'regno'           => $t->regno,
                'email'           => $t->email,
                'type_label'      => self::TYPE_LABELS[(int) $t->role_id] ?? '—',
                'state_name'      => $states[$t->artist_state] ?? null,
                'verified_status' => $t->verified_status === null ? null : (int) $t->verified_status,
            ])->values(),
            'counts' => ['pending' => (int) ($counts['pending'] ?? 0), 'accepted' => (int) ($counts['accepted'] ?? 0),
                'rejected' => (int) ($counts['rejected'] ?? 0), 'cancelled' => (int) ($counts['cancelled'] ?? 0)],
            'is_zcc' => $isZcc,
            'meta'   => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total(),
                'from' => $page->firstItem(), 'to' => $page->lastItem()],
        ]);
    }

    public function store(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'to_zcc_id' => ['required', 'integer'],
            'reason'    => ['required', 'string', 'min:5', 'max:1000'],
        ], ['reason.required' => 'Enter the reason for the transfer; the receiving ZCC sees it.']);
        $this->transfers->request($request->user(), $id, (int) $data['to_zcc_id'], trim($data['reason']));

        return $this->success(null, 'Transfer request sent. The artist stays with your ZCC until the receiving ZCC accepts it.');
    }

    public function accept(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['nullable', 'string', 'max:1000']]);
        $this->transfers->accept($request->user(), $id, trim((string) ($data['remarks'] ?? '')) ?: null);

        return $this->success(null, 'Transfer accepted. The artist is now managed by your ZCC.');
    }

    public function reject(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['remarks' => ['required', 'string', 'max:1000']], ['remarks.required' => 'Enter the reason for rejecting the transfer.']);
        $this->transfers->reject($request->user(), $id, trim($data['remarks']));

        return $this->success(null, 'Transfer rejected. The artist stays with the current ZCC.');
    }

    public function cancel(Request $request, int $id): JsonResponse
    {
        $this->transfers->cancel($request->user(), $id);

        return $this->success(null, 'Transfer request withdrawn.');
    }
}
