<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AccountEraser;
use App\Services\NotificationService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * DPDP Data Requests (module /data-requests): correction and erasure requests
 * sent from Privacy & Data Settings. Admins see every request; ZCC Nodal
 * Officers see those of artists in their member States / UTs.
 *
 *   GET   /data-requests?status=&type=&search=&page=
 *   GET   /data-requests/{id}
 *   PATCH /data-requests/{id}   {status: in_progress|completed|rejected, resolution, confirm_erasure}
 *
 * Completing an erasure request erases the account (App\Services\AccountEraser).
 * Completing a correction records the outcome; the officer makes the change
 * on the artist / partner record (link in the response).
 */
class DataRequestController extends Controller
{
    use ApiResponse, ConsoleScope;

    private const TYPE_LABELS = [5 => 'Individual Artist', 6 => 'Artist Group', 7 => 'Artist Institution', 11 => 'Engagement Partner'];
    private const OPEN = ['pending', 'in_progress'];

    public function __construct(
        private readonly NotificationService $notifications,
        private readonly AccountEraser $eraser,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['open', 'pending', 'in_progress', 'completed', 'rejected', 'withdrawn'])],
            'type'   => ['nullable', Rule::in(['correction', 'erasure'])],
            'search' => ['nullable', 'string', 'max:100'],
            'page'   => ['nullable', 'integer', 'min:1'],
        ]);

        $base = $this->baseQuery();
        $page = (clone $base)
            ->when(($f['status'] ?? null) === 'open', fn ($q) => $q->whereIn('d.status', self::OPEN))
            ->when(($f['status'] ?? 'open') !== 'open' && isset($f['status']), fn ($q) => $q->where('d.status', $f['status']))
            ->when($f['type'] ?? null, fn ($q, $t) => $q->where('d.type', $t))
            ->when($f['search'] ?? null, fn ($q, $s) => $q->where(fn ($w) => $w
                ->where('u.regno', 'ilike', "%{$s}%")->orWhere('u.full_name', 'ilike', "%{$s}%")->orWhere('u.account_name', 'ilike', "%{$s}%")
                ->orWhereRaw('d.id::text = ?', [ltrim($s, '#')])))
            ->orderByRaw("CASE WHEN d.status IN ('pending','in_progress') THEN 0 ELSE 1 END")
            ->orderBy('d.created_at')
            ->paginate(20, ['d.*', 'u.full_name', 'u.account_name', 'u.regno', 'u.role_id as user_role'], 'page', (int) ($f['page'] ?? 1));

        return $this->success([
            'items' => collect($page->items())->map(fn ($r) => $this->row($r))->values(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total(), 'from' => $page->firstItem(), 'to' => $page->lastItem()],
            'counts' => [
                'open' => (clone $base)->whereIn('d.status', self::OPEN)->count(),
                'overdue' => (clone $base)->whereIn('d.status', self::OPEN)->where('d.created_at', '<', now()->subDays(config('dpdp.request_due_days', 30)))->count(),
            ],
            'due_days' => (int) config('dpdp.request_due_days', 30),
        ]);
    }

    public function show(int $id): JsonResponse
    {
        return $this->success($this->detail($this->find($id)));
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $r = $this->find($id);
        if (! in_array($r->status, self::OPEN, true)) {
            return $this->error('This request is already closed.', 409, 'request_closed');
        }

        $data = $request->validate([
            'status'          => ['required', Rule::in(['in_progress', 'completed', 'rejected'])],
            'resolution'      => [in_array($request->input('status'), ['completed', 'rejected'], true) ? 'required' : 'nullable', 'string', 'max:2000'],
            'confirm_erasure' => [$r->type === 'erasure' && $request->input('status') === 'completed' ? 'accepted' : 'nullable'],
        ], [
            'resolution.required'      => 'Record the outcome / reason; it is shown to the user.',
            'confirm_erasure.accepted' => 'Confirm that the account and its personal data are to be erased. This cannot be undone.',
        ]);

        $actor = $request->user();
        $user = User::query()->find($r->user_id);
        $erase = $r->type === 'erasure' && $data['status'] === 'completed';

        // Tell the user before an erasure removes their contact details.
        if ($user && $data['status'] !== 'in_progress') {
            $label = $r->type === 'erasure' ? 'account deletion' : 'data correction';
            $this->notifications->notify($user->id, 'Your '.$label.' request #'.$r->id.' was '.($data['status'] === 'completed' ? 'completed' : 'rejected'),
                $data['resolution'] ?? null, '/privacy-settings');
        }

        DB::transaction(function () use ($r, $data, $actor, $user, $erase) {
            DB::table('data_requests')->where('id', $r->id)->update([
                'status' => $data['status'],
                'resolution' => $data['resolution'] ?? $r->resolution,
                'resolved_by' => $data['status'] === 'in_progress' ? null : $actor->id,
                'resolved_at' => $data['status'] === 'in_progress' ? null : now(),
                'updated_at' => now(),
            ]);
            if ($erase && $user) {
                $this->eraser->erase($user, $actor->id);
            }
        });

        $message = match (true) {
            $erase => 'The request is completed and the account\'s personal data has been erased.',
            $data['status'] === 'completed' => 'The request is marked completed.',
            $data['status'] === 'rejected' => 'The request is rejected. The user has been informed.',
            default => 'The request is marked in progress.',
        };

        return $this->success($this->detail($this->find($id)), $message);
    }

    // ---------------------------------------------------------------------

    /** Requests the viewer may handle: all for Admins; a ZCC's own artists for Nodal Officers. */
    private function baseQuery()
    {
        return DB::table('data_requests as d')
            ->leftJoin('users as u', 'u.id', '=', 'd.user_id')
            ->when(ZccScope::isZcc(), fn ($q) => ZccScope::apply($q->whereIn('u.role_id', [5, 6, 7]), 'u'));
    }

    private function find(int $id): object
    {
        $r = $this->baseQuery()->where('d.id', $id)
            ->first(['d.*', 'u.full_name', 'u.account_name', 'u.regno', 'u.role_id as user_role', 'u.active as user_active']);
        abort_unless($r, 404, 'Request not found.');

        return $r;
    }

    private function row(object $r): array
    {
        $role = (int) ($r->user_role ?? $r->role);

        return [
            'id' => (int) $r->id, 'type' => $r->type, 'status' => $r->status,
            'user_id' => (int) $r->user_id, 'regno' => $r->regno, 'name' => $r->account_name ?: $r->full_name,
            'account_type' => self::TYPE_LABELS[$role] ?? 'Console user',
            'fields' => $r->fields ? array_column(json_decode($r->fields, true), 'label') : [],
            'created_at' => $r->created_at, 'resolved_at' => $r->resolved_at,
            'overdue' => in_array($r->status, self::OPEN, true) && now()->subDays(config('dpdp.request_due_days', 30))->gt($r->created_at),
        ];
    }

    private function detail(object $r): array
    {
        $role = (int) ($r->user_role ?? $r->role);

        return $this->row($r) + [
            'fields' => $r->fields ? json_decode($r->fields, true) : [],
            'details' => $r->details,
            'resolution' => $r->resolution,
            'resolved_by' => $r->resolved_by ? DB::table('users')->where('id', $r->resolved_by)->value('full_name') : null,
            'account_active' => (int) ($r->user_active ?? 0) === 1,
            // Where the officer makes a correction (console page path, without the console prefix).
            'record_url' => match (true) {
                in_array($role, [5, 6, 7], true) => '/artist/preview?id='.$r->user_id,
                $role === 11 => '/engagement-partners/view?id='.$r->user_id,
                default => '/users',
            },
            'ip_address' => $r->ip_address,
            'retention_notice' => 'Erasure keeps the registration number, verification history, engagement records, the consent log and this request, as required for audit.',
        ];
    }
}
