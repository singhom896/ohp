<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\ArtistProfileService;
use App\Services\ConsentService;
use App\Services\NotificationService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/**
 * Privacy & Data Settings (module /privacy-settings, every signed-in user):
 * the data principal's rights under the DPDP Act 2023.
 *
 *   GET  /privacy                         consents, consent history, requests
 *   POST /privacy/directory               {enabled}: public directory consent (artists), applies at once
 *   POST /privacy/requests                {type: correction|erasure, fields[], details, confirm}
 *   POST /privacy/requests/{id}/withdraw  withdraw an open request
 *
 * Correction / erasure requests are sent to the Admins and, for artists, the
 * Nodal Officers of their Zonal Cultural Centre(s), who act on them.
 */
class PrivacyController extends Controller
{
    use ApiResponse;

    /** Fields that cannot be edited by the user once given; corrections go through a request. */
    public const CORRECTABLE = [
        'full_name' => 'Name',
        'email'     => 'Email',
        'mobile'    => 'Mobile',
        'state'     => 'State / UT',
        'district'  => 'District',
    ];

    private const ARTIST_TABLES = [5 => 'artist_registrations', 6 => 'artist_group_details', 7 => 'artist_institution_details'];

    public function __construct(
        private readonly ConsentService $consents,
        private readonly NotificationService $notifications,
    ) {}

    public function show(Request $request): JsonResponse
    {
        return $this->success($this->payload($request->user()));
    }

    /** Give or withdraw the optional public directory consent; takes effect immediately. */
    public function directory(Request $request): JsonResponse
    {
        $user = $request->user();
        $table = self::ARTIST_TABLES[(int) $user->role_id] ?? null;
        if (! $table) {
            return $this->error('The public artist directory applies to artist accounts only.', 422, 'not_applicable');
        }
        $enabled = $request->validate(['enabled' => ['required', 'boolean']])['enabled'];
        $enabled = (bool) $enabled;

        DB::transaction(function () use ($user, $table, $enabled) {
            DB::table($table)->where('user_id', $user->id)->update(['public_profile' => $enabled, 'updated_at' => now()]);
            // A draft / submitted profile update must not undo the choice when it is approved later.
            DB::table('artist_profile_revisions')->where('user_id', $user->id)->whereIn('status', ['draft', 'submitted'])
                ->update(['snapshot' => DB::raw("jsonb_set(snapshot, '{values,public_profile}', '".($enabled ? 'true' : 'false')."'::jsonb, true)")]);
        });
        $this->consents->record($user, ['public_directory' => $enabled], ConsentService::SOURCE_PRIVACY, $request);

        return $this->success($this->payload($user->fresh()), $enabled
            ? 'Your verified profile will be shown in the public artist directory.'
            : 'Your profile has been removed from the public artist directory.');
    }

    public function storeRequest(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'type'              => ['required', Rule::in(['correction', 'erasure'])],
            'fields'            => ['required_if:type,correction', 'array', 'max:'.count(self::CORRECTABLE)],
            'fields.*.field'    => ['required', 'distinct', Rule::in(array_keys(self::CORRECTABLE))],
            'fields.*.requested'=> ['required', 'string', 'max:255'],
            'details'           => [$request->input('type') === 'erasure' ? 'nullable' : 'required', 'string', 'max:2000'],
            'confirm'           => ['required_if:type,erasure', 'accepted_if:type,erasure'],
        ], [
            'fields.required_if'          => 'Select at least one field to correct.',
            'fields.*.requested.required' => 'Enter the correct value.',
            'details.required'            => 'Explain the correction (attach nothing here; the officer may contact you for proof).',
            'confirm.accepted_if'         => 'Please confirm that you have read the retention notice.',
            'confirm.required_if'         => 'Please confirm that you have read the retention notice.',
        ]);

        $open = DB::table('data_requests')->where('user_id', $user->id)->where('type', $data['type'])
            ->whereIn('status', ['pending', 'in_progress'])->exists();
        if ($open) {
            return $this->error('You already have an open '.$data['type'].' request. Please wait for it to be processed.', 409, 'request_open');
        }

        $fields = $data['type'] === 'correction'
            ? collect($data['fields'])->map(fn ($f) => [
                'field' => $f['field'], 'label' => self::CORRECTABLE[$f['field']],
                'current' => $this->currentValue($user, $f['field']), 'requested' => trim($f['requested']),
            ])->values()->all()
            : null;

        $id = DB::table('data_requests')->insertGetId([
            'user_id' => $user->id, 'role' => (int) $user->role_id, 'type' => $data['type'],
            'fields' => $fields ? json_encode($fields) : null, 'details' => $data['details'] ?? null, 'status' => 'pending',
            'ip_address' => $request->ip(), 'user_agent' => mb_substr((string) $request->userAgent(), 0, 500),
            'created_at' => now(), 'updated_at' => now(),
        ]);

        $label = $data['type'] === 'erasure' ? 'account deletion / erasure' : 'data correction';
        $this->notifications->notify($this->handlers($user), 'DPDP '.$label.' request #'.$id,
            sprintf('%s (%s) has requested %s. Please process it within the statutory time limit.', $user->full_name ?: 'A user', $user->regno ?: 'ID '.$user->id, $label), '/data-requests?id='.$id);
        $this->notifications->notify($user->id, 'Your '.$label.' request was received',
            'Request #'.$id.' has been sent to the officer responsible for your account. You will be informed of the outcome.', '/privacy-settings');

        return $this->success($this->payload($user), 'Your '.$label.' request has been submitted (request #'.$id.').', 201);
    }

    public function withdraw(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $updated = DB::table('data_requests')->where('id', $id)->where('user_id', $user->id)->where('status', 'pending')
            ->update(['status' => 'withdrawn', 'resolved_at' => now(), 'updated_at' => now()]);
        abort_unless($updated, 404, 'No pending request found.');

        return $this->success($this->payload($user), 'Your request has been withdrawn.');
    }

    // ---------------------------------------------------------------------

    private function payload(User $user): array
    {
        $table = self::ARTIST_TABLES[(int) $user->role_id] ?? null;
        $detail = $table ? DB::table($table)->where('user_id', $user->id)->first(['public_profile']) : null;
        $current = $this->consents->current($user->id);

        return [
            'notice_version' => (string) config('dpdp.notice_version'),
            'directory' => [
                'applicable' => $table !== null,
                'enabled' => $detail ? (bool) $detail->public_profile : (bool) ($current['public_directory'] ?? false),
                'has_profile' => $detail !== null,
                'verified' => (int) $user->verified_status === 1,
            ],
            'consents' => [
                'terms_accepted_at' => $user->terms_accepted_at,
                'privacy_accepted_at' => $user->privacy_accepted_at,
                'policy_version' => $user->policy_version,
                'current' => $current,
            ],
            'history' => $this->consents->history($user->id),
            'correctable' => collect(self::CORRECTABLE)->map(fn ($label, $field) => [
                'field' => $field, 'label' => $label, 'current' => $this->currentValue($user, $field),
            ])->values(),
            'requests' => DB::table('data_requests')->where('user_id', $user->id)->orderByDesc('id')->limit(20)
                ->get(['id', 'type', 'fields', 'details', 'status', 'resolution', 'resolved_at', 'created_at'])
                ->map(fn ($r) => [
                    'id' => $r->id, 'type' => $r->type, 'fields' => $r->fields ? json_decode($r->fields, true) : [],
                    'details' => $r->details, 'status' => $r->status, 'resolution' => $r->resolution,
                    'resolved_at' => $r->resolved_at, 'created_at' => $r->created_at,
                ]),
            'retention_notice' => 'Your account will be closed and personal data erased once the request is approved, except records the '
                .'law requires us to keep: consent and audit logs (kept for at least one year), and registration, verification and '
                .'engagement records needed for statutory, audit or legal purposes. These are kept only as long as required, then deleted.',
        ];
    }

    private function currentValue(User $user, string $field): string
    {
        return match ($field) {
            'state'    => (string) (DB::table('states')->where('id', $user->state)->value('StateName') ?? ''),
            'district' => (string) (DB::table('districts')->where('id', $user->district)->value('DistrictName') ?? ''),
            'email'    => (string) ($user->email ?: $user->owner?->email),
            default    => (string) $user->{$field},
        };
    }

    /** Admins, plus the Nodal Officers of the artist's ZCC(s). */
    private function handlers(User $user): array
    {
        $ids = User::query()->whereIn('role_id', [1, 2])->where('active', 1)->pluck('id');
        if (isset(ArtistProfileService::TYPES[(int) $user->role_id])) {
            $ids = $ids->merge(ZccScope::officialsFor($user)->pluck('id'));
        }

        return $ids->map(fn ($id) => (int) $id)->unique()->reject(fn ($id) => $id === (int) $user->id)->values()->all();
    }
}
