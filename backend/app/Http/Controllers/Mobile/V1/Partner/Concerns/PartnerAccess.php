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
        return Requirement::query()->where('organisation_id', $this->partnerUser($request)->id)->findOrFail($id);
    }

    protected function matchBase(int $partnerId)
    {
        return \App\Models\BookingMatch::query()->join('booking_requirements as r', 'r.id', '=', 'booking_matches.requirement_id')
            ->where('r.organisation_id', $partnerId)->where('r.status', '!=', 'draft');
    }

    protected function canPost(User $partner): bool
    {
        return (int) $partner->active === 1 && $this->profileOf($partner)->completed_at !== null;
    }
}
