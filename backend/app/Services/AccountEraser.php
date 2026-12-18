<?php

namespace App\Services;

use App\Models\User;
use App\Support\KycStorage;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

/**
 * DPDP: erasure of an account's personal data, run when an officer completes
 * an erasure request (Data Requests). Irreversible.
 *
 * Erased: name, email, mobile, address, date of birth, gender, designation,
 * photograph, identity proof (file deleted), partner contact details and
 * supporting document (file deleted). The account is deactivated, so it can
 * no longer sign in, and it leaves the public directory.
 *
 * Kept (statutory / audit retention): the account row with its registration
 * number, role and location, verification history, engagement / booking
 * records, the consent log (user_consents) and the request (data_requests).
 * Artist Group accounts owned by an erased Individual Artist are deactivated.
 */
class AccountEraser
{
    public const ERASED_NAME = 'Erased User';

    private const DETAIL_TABLES = ['artist_registrations', 'artist_group_details', 'artist_institution_details'];

    public function erase(User $user, int $actorId): void
    {
        $files = [];

        DB::transaction(function () use ($user, $actorId, &$files) {
            DB::table('users')->where('id', $user->id)->update([
                'full_name' => self::ERASED_NAME, 'firstname' => null, 'lastname' => null, 'father_name' => null,
                'email' => null, 'mobile' => null, 'address' => null, 'dob' => null, 'gender' => null, 'designation' => null,
                'email_verified_at' => null, 'mobile_verified_at' => null,
                'password' => Hash::make(Str::random(64)),
                'active' => 0, 'updated_by' => $actorId, 'updated_at' => now(),
            ]);

            foreach (self::DETAIL_TABLES as $table) {
                $row = DB::table($table)->where('user_id', $user->id)->first();
                if (! $row) {
                    continue;
                }
                $update = ['public_profile' => false, 'updated_at' => now()];
                foreach (['identity_document', 'profile_photo'] as $column) {
                    if (Schema::hasColumn($table, $column)) {
                        $files[] = $row->{$column} ?? null;
                        $update[$column] = null;
                    }
                }
                if ($table === 'artist_registrations') {
                    $update['stage_name'] = null;
                    $update['biography'] = null;
                }
                DB::table($table)->where('id', $row->id)->update($update);
            }

            $partner = DB::table('engagement_partner_profiles')->where('user_id', $user->id)->first();
            if ($partner) {
                $files[] = $partner->document_path;
                DB::table('engagement_partner_profiles')->where('id', $partner->id)->update([
                    'contact_person' => self::ERASED_NAME, 'official_email' => null, 'contact_number' => null, 'address' => null,
                    'document_path' => null, 'document_no' => null, 'updated_at' => now(),
                ]);
            }

            // Identity proofs kept in profile update snapshots.
            $revisions = DB::table('artist_profile_revisions')->where('user_id', $user->id)
                ->whereRaw("COALESCE(snapshot->'files'->>'identity_document', '') <> ''")
                ->get(['id', DB::raw("snapshot->'files'->>'identity_document' as doc")]);
            foreach ($revisions as $r) {
                $files[] = $r->doc;
            }
            if ($revisions->isNotEmpty()) {
                DB::table('artist_profile_revisions')->whereIn('id', $revisions->pluck('id'))
                    ->update(['snapshot' => DB::raw("jsonb_set(snapshot, '{files,identity_document}', 'null'::jsonb)")]);
            }

            // Group accounts managed from this login have no login of their own.
            DB::table('users')->where('owner_user_id', $user->id)->update(['active' => 0, 'updated_by' => $actorId, 'updated_at' => now()]);
        });

        ActivityLog::record('erased', 'Erased the personal data of account #'.$user->id.' (DPDP erasure request)', 'users', (int) $user->id,
            ['files_deleted' => count(array_unique(array_filter($files)))], null, $actorId);

        // Files go once the database no longer points to them.
        foreach (array_unique(array_filter($files)) as $path) {
            KycStorage::delete($path);
        }
    }
}
