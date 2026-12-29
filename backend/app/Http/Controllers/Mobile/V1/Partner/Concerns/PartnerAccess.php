<?php

namespace App\Http\Controllers\Mobile\V1\Partner\Concerns;

use App\Models\BookingRequirement as Requirement;
use App\Models\EngagementPartnerProfile;
use App\Models\User;
use Illuminate\Http\Request;

trait PartnerAccess
{
    protected function profileOf(User $partner): EngagementPartnerProfile
    {
        return EngagementPartnerProfile::query()->firstOrCreate(['user_id' => $partner->id], [
            'organisation_name' => $partner->account_name ?: $partner->full_name,
            'partner_type' => $partner->organisation_type ?: EngagementPartnerProfile::TYPES[0],
            'contact_person' => $partner->full_name,
            'official_email' => $partner->email,
            'contact_number' => $partner->mobile,
            'state_id' => $partner->state ?: null,
            'district_id' => $partner->district ?: null,
        ]);
    }

    protected function mine(Request $request, int $id): Requirement
    {
        return Requirement::query()->where('organisation_id', $this->posterUser($request)->id)->findOrFail($id);
    }

    /** Zonal Cultural Centre / Cultural Centre: posts as the centre, without an Engagement Partner profile. */
    protected static function isCentre(User $user): bool
    {
        return in_array((int) $user->role_id, \App\Support\ZccScope::ROLES, true);
    }

    /** Contact details the opportunity form starts with: the partner profile, or the centre's own account. */
    protected function contactDefaults(User $partner): array
    {
        if (self::isCentre($partner)) {
            return [
                'contact_name' => (string) $partner->full_name,
                'contact_mobile' => (string) $partner->mobile,
                'contact_email' => (string) $partner->email,
                'state_id' => $partner->state ? (string) $partner->state : '',
                'district_id' => $partner->district ? (string) $partner->district : '',
                'city' => '',
            ];
        }
        $p = $this->profileOf($partner);

        return [
            'contact_name' => $p->contact_person ?: $partner->full_name,
            'contact_mobile' => $p->contact_number ?: $partner->mobile,
            'contact_email' => $p->official_email ?: $partner->email,
            'state_id' => $p->state_id ? (string) $p->state_id : '',
            'district_id' => $p->district_id ? (string) $p->district_id : '',
            'city' => $p->city ?? '',
        ];
    }

    protected function matchBase(int $partnerId)
    {
        return \App\Models\BookingMatch::query()->join('booking_requirements as r', 'r.id', '=', 'booking_matches.requirement_id')
            ->where('r.organisation_id', $partnerId)->where('r.status', '!=', 'draft');
    }

    protected function canPost(User $partner): bool
    {
        // Partners need a completed organisation profile; ZCC / Cultural Centre accounts only need to be active.
        return (int) $partner->active === 1 && (self::isCentre($partner) || $this->profileOf($partner)->completed_at !== null);
    }
}
