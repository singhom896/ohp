<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Api\Concerns\ConsoleScope;
use App\Models\ArtistRegistration;
use App\Models\ZonalCulturalCentre;
use App\Services\NotificationService;
use App\Support\ZccScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Artist Management -> Artist Registration, as JSON.
 *
 * Validation, registration-number generation, uploads, awards, portfolio
 * links, status history and the set-password email live in
 * ArtistRegistrationBase (persistRegistration, artistList, previewData, ...).
 *
 *   GET   /artists                    ?search=&registration_status=&registration_type=&page=
 *   GET   /artists/form-options       ?id=  (dropdowns + existing data for the form)
 *   GET   /artists/{id}               preview
 *   POST  /artists                    create (multipart)
 *   POST  /artists/{id}               update (multipart)
 *   PATCH /artists/{id}/status        { status: approved|rejected|returned, remarks }
 *                                     (returned = "Request Changes", verified_status 3)
 *
 * ZCC officials (role 8) see and act on artists of their member States / UTs
 * only (App\Support\ZccScope).
 */
class ArtistRegistrationController extends ArtistRegistrationBase
{
    use ApiResponse, ConsoleScope;

    private const TYPE_LABELS = [
        'individual'    => 'Individual Artist',
        'group'         => 'Artist Group',
        'institutional' => 'Institute / Organization',
    ];

    /** users.verified_status */
    public const STATUS_LABELS = ['0' => 'Pending', '1' => 'Verified', '2' => 'Rejected', '3' => 'Changes Requested'];

    public function __construct(private readonly NotificationService $notifications) {}

    public function index(Request $request): JsonResponse
    {
        $page = $this->artistList($this->validateListFilters($request));

        return $this->success([
            'items' => collect($page->items())->map(fn ($a) => [
                'user_id'             => (int) $a->user_id,
                'regno'               => $a->regno ?: 'AR-' . str_pad((string) $a->user_id, 8, '0', STR_PAD_LEFT),
                'registration_type'   => $a->registration_type,
                'registration_type_label' => self::TYPE_LABELS[$a->registration_type] ?? '—',
                'display_name'        => $a->display_name ?: $a->applicant_name,
                'applicant_name'      => $a->applicant_name,
                'country_name'        => $a->country_name,
                'region_name'         => $a->region_name,
                'email'               => \App\Support\Pii::email($a->email),
                'mobile'              => \App\Support\Pii::mobile($a->mobile),
                'art_form_names'      => $a->art_form_names,
                'verified_status'     => $a->verified_status === null ? null : (int) $a->verified_status,
                'account_status'      => \App\Support\AccountStatus::effective($a),
                'pending_update_id'   => $a->pending_update_id ? (int) $a->pending_update_id : null,
                'registration_status' => $a->registration_status,
                'submitted_at'        => $a->submitted_at,
            ])->values(),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page'    => $page->lastPage(),
                'per_page'     => $page->perPage(),
                'total'        => $page->total(),
                'from'         => $page->firstItem(),
                'to'           => $page->lastItem(),
            ],
            'type_labels'  => self::TYPE_LABELS,
            'status_labels'=> self::STATUS_LABELS,
            'zcc'          => $this->zccInfo(),
        ]);
    }

    public function formOptions(Request $request): JsonResponse
    {
        $data = $this->registrationFormData($request->integer('id') ?: null);

        // Show existing upload links on the edit form.
        foreach (['individual', 'group', 'institution'] as $key) {
            if ($data[$key]) {
                $data[$key] = $this->withFileUrls($data[$key]);
            }
        }

        return $this->success($data + ['type_labels' => self::TYPE_LABELS]);
    }

    /**
     * GET artists/{id}/history: the artist's whole history (registration, profile
     * saves, review decisions, update requests), as on the artist's My Application
     * > History, for the Registered Artist list. Same access rules as show().
     */
    public function history(int $id, \App\Services\ArtistRevisionService $revisions): JsonResponse
    {
        $artist = \App\Models\User::query()->whereIn('role_id', [5, 6, 7])->findOrFail($id);

        if (ZccScope::isZcc()) {
            ZccScope::authorizeView($artist); // incl. a ZCC asked to take the artist over
        } elseif (hasCountryAccess()) {
            abort_if((int) $artist->country_id !== (int) $this->countryId(), 403, 'You can view registrations only for your assigned country.');
        }

        return $this->success([
            'artist' => ['id' => $artist->id, 'name' => $artist->full_name, 'regno' => $artist->regno],
        ] + $revisions->timeline($artist, (int) auth()->id()));
    }

    public function show(int $id): JsonResponse
    {
        $data = $this->previewData($id);
        $artist = $data['artist'];

        if (ZccScope::isZcc()) {
            ZccScope::authorizeView($artist); // incl. a ZCC asked to take the artist over (read-only)
        } elseif (hasCountryAccess()) {
            abort_if(
                (int) $artist->country_id !== (int) $this->countryId(),
                403,
                'You can view registrations only for your assigned country.'
            );
        }

        foreach (['individual', 'group', 'institution'] as $key) {
            if ($data[$key]) {
                $data[$key] = $this->withFileUrls($data[$key]);
            }
        }
        $data['awards'] = collect($data['awards'])->map(function ($a) {
            $a->certificate_url = $this->uploadUrl($a->certificate_path ?? null);
            return $a;
        });
        $data['type_label'] = self::TYPE_LABELS[$data['type']] ?? '—';
        // Filled from the artist's own My Profile form (India State/UT + district).
        $data['state_name'] = $artist->state ? \DB::table('states')->where('id', $artist->state)->value('StateName') : null;
        $data['district_name'] = $artist->district ? \DB::table('districts')->where('id', $artist->district)->value('DistrictName') : null;
        $data['can_change_status'] = (int) $artist->verified_status === 0 && $this->can('/artist', 'edit');
        $data['status_label'] = self::STATUS_LABELS[(string) (int) $artist->verified_status] ?? '—';
        // Performance calls (physical / online). A ZCC must see a completed one before approving / rejecting.
        $data['performances'] = app(\App\Services\ArtistPerformanceService::class)->history((int) $artist->id);
        $data['performance_centres'] = $data['can_change_status'] ? \App\Services\ArtistPerformanceService::centres() : [];
        $data['performance_required'] =ZccScope::isZcc() && ! \App\Services\ArtistPerformanceService::hasCompleted((int) $artist->id);
        $data['can_close_performance'] = in_array((int) $artist->verified_status, [0, 3], true) && $this->can('/artist', 'edit');
        // Remarks sent with the latest "Request Changes".
        $data['changesRequested'] = (int) $artist->verified_status === 3
            ? \DB::table('artist_status_histories')->where('user_id', $artist->id)->where('new_status', 3)->latest('id')->value('remarks')
            : null;
        // Submission x of 3, 6-month lock and permanent block after the 3rd rejection.
        $data['attempts'] = \App\Support\RegistrationAttempts::state($artist);
        // The ZCC the artist was transferred to, otherwise every ZCC whose member States include the artist's State / UT.
        $data['zccs'] = ZonalCulturalCentre::query()->whereIn('id', ZccScope::zccIdsFor($artist))->orderBy('position')
            ->get(['id', 'code', 'name', 'headquarters', 'kind']);
        // ZCC transfer: pending request, past requests, and the ZCCs this viewer may transfer the artist to.
        $transfers = app(\App\Services\ZccTransferService::class);
        $data['zcc_transfer'] = $transfers->pendingFor((int) $artist->id, auth()->user());
        $data['zcc_transfer_history'] = $transfers->historyFor((int) $artist->id, auth()->user());
        $data['transfer_targets'] = $this->can('/zcc-transfers', 'create') ? $transfers->targetsFor($artist, auth()->user()) : [];
        // Opened only because of a pending transfer to the viewer's ZCC: read-only until accepted.
        $data['view_only'] = ZccScope::isZcc() && ! ZccScope::canAccess($artist);
        if ($data['view_only']) {
            $data['can_change_status'] = false;
            $data['can_close_performance'] = false;
        }

        return $this->success($data);
    }

    public function store(Request $request): JsonResponse
    {
        $request->request->remove('id');
        [$artist] = $this->persistRegistration($request);

        return $this->success(
            ['id' => $artist->id, 'regno' => $artist->regno],
            'Artist registration created successfully. Account setup instructions were emailed to the applicant.',
            201
        );
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $request->merge(['id' => $id]);
        [$artist] = $this->persistRegistration($request);

        return $this->success(['id' => $artist->id], 'Artist registration updated successfully.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $request->merge(['id' => $id]);
        $validated = $this->applyStatusChange($request);
        $status = $validated['status'];
        $remarks = trim((string) ($validated['remarks'] ?? '')) ?: null;

        // In-app notification to the artist (shown on their dashboard bell).
        [$title, $body] = match ($status) {
            ArtistRegistration::STATUS_APPROVED => ['Your registration has been verified', $remarks ?? 'Your artist profile is now verified and listed on '.config('portal.name').'.'],
            ArtistRegistration::STATUS_RETURNED => ['Changes requested on your registration', $remarks],
            default => ['Your registration was not verified', $remarks],
        };
        $this->notifications->notify($id, $title, $body, $status === ArtistRegistration::STATUS_APPROVED ? '/application' : '/profile');

        return $this->success(
            ['status' => $status],
            match ($status) {
                ArtistRegistration::STATUS_APPROVED => 'Artist registration verified successfully.',
                ArtistRegistration::STATUS_RETURNED => 'Changes requested. The artist has been informed and can update the profile.',
                default => 'Artist registration rejected successfully.',
            }
        );
    }

    /** Signed-in ZCC official's centre and member States / UTs (null for other roles). */
    private function zccInfo(): ?array
    {
        if (! ZccScope::isZcc()) {
            return null;
        }
        $zcc = ZccScope::centre();

        return [
            'code'   => $zcc?->code,
            'name'   => $zcc?->name,
            'headquarters' => $zcc?->headquarters,
            'states' => $zcc ? \DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')
                ->where('z.zcc_id', $zcc->id)->orderBy('s.StateName')->pluck('s.StateName') : [],
            // State / UT filter of the list.
            'state_options' => $zcc ? \DB::table('zcc_states as z')->join('states as s', 's.id', '=', 'z.state_id')
                ->where('z.zcc_id', $zcc->id)->orderBy('s.StateName')->distinct()->get(['s.id', 's.StateName as name']) : [],
        ];
    }

    /** Add *_url fields for every stored upload path on a detail row. */
    private function withFileUrls(object $detail): object
    {
        $detail = clone $detail;
        foreach (['profile_photo', 'identity_document', 'institution_logo', 'authorization_letter', 'brochure_path', 'registration_certificate'] as $col) {
            if (property_exists($detail, $col)) {
                $detail->{$col . '_url'} = $this->uploadUrl($detail->{$col});
            }
        }
        foreach (['supporting_document', 'supporting_documents'] as $col) {
            if (property_exists($detail, $col)) {
                $detail->{$col . '_urls'} = collect(array_filter(explode(',', (string) $detail->{$col})))
                    ->map(fn ($p) => $this->uploadUrl(trim($p)))->values();
            }
        }

        return $detail;
    }
}
