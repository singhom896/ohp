<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AccountStatusService;
use App\Support\AccountStatus;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Account Suspend / Revoke (web + mobile console).
 *   GET  /account-status/{id}   current status, allowed actions, history
 *   POST /account-status/{id}   { action: suspend|reinstate|revoke|restore, reason, until? }
 * Who may act is decided by AccountStatusService (Super Admin; ZCC for artists and partners of its own States / UTs; Cultural Centres: artists who chose them, partners All India).
 */
class AccountStatusController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly AccountStatusService $service) {}

    public function show(Request $request, int $id): JsonResponse
    {
        $actor = $request->user();
        $target = User::query()->findOrFail($id);
        abort_unless($this->service->mayManage($actor, $target), 403, 'You cannot view the account status of this account.');

        return $this->success($this->payload($actor, $target));
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'action' => ['required', Rule::in(AccountStatusService::ACTIONS)],
            'reason' => ['nullable', 'string', 'max:2000', Rule::requiredIf(fn () => in_array($request->input('action'), ['suspend', 'revoke'], true))],
            'until' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:today'],
            'confirm' => [Rule::requiredIf(fn () => $request->input('action') === 'revoke'), 'accepted_if:action,revoke'],
        ], [
            'reason.required' => 'Please give the reason; it is shown to the account holder.',
            'until.after_or_equal' => 'The suspension end date cannot be in the past.',
            'confirm.required' => 'Please confirm that you want to revoke this account.',
            'confirm.accepted_if' => 'Please confirm that you want to revoke this account.',
        ]);

        $actor = $request->user();
        $target = $this->service->apply($actor, $id, $data);
        $message = match ($data['action']) {
            'suspend' => 'Account suspended. The holder can still sign in but cannot make any changes, and has been informed.',
            'revoke' => 'Account revoked. The holder has been signed out and informed.',
            'reinstate' => 'Suspension revoked. The account can be used again.',
            default => 'Account restored. It can be used again.',
        };

        return $this->success($this->payload($actor, $target), $message);
    }

    private function payload(User $actor, User $target): array
    {
        return AccountStatus::summary($target) + [
            'user_id' => $target->id,
            'role_id' => (int) $target->role_id,
            'actions' => $this->service->allowedActions($actor, $target),
            'history' => $this->service->history((int) $target->id),
        ];
    }
}
