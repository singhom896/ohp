<?php

namespace Database\Seeders;

use App\Models\User;
use App\Support\ZccScope;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/**
 * Dummy approver logins for the reviewing institutions (CCRT, Kalakshetra, NSD,
 * SNA; migration 2026_12_14_000002_add_reviewing_institutions). Each is a role-8
 * account linked to its institution, so it approves the artists who chose it,
 * exactly like a ZCC official.
 *
 *   php artisan db:seed --class=InstitutionApproverSeeder
 *
 * Password: INSTITUTION_APPROVER_PASSWORD from .env, else a random one per account (shown once at the end).
 * Safe to re-run: an existing account is kept (its password is not changed).
 */
class InstitutionApproverSeeder extends Seeder
{
    private const INDIA = 104;

    /** institution code => login email prefix */
    private const LOGINS = ['CCRT' => 'ccrt', 'KF' => 'kalakshetra', 'NSD' => 'nsd', 'SNA' => 'sna'];

    public function run(): void
    {
        $password = (string) config('portal.institution_approver_password');
        $rows = [];

        foreach (self::LOGINS as $code => $prefix) {
            $inst = DB::table('zonal_cultural_centres')->where('code', $code)->where('kind', 'institution')->first();
            if (! $inst) {
                $this->command?->warn("Institution {$code} not found: run the migration first.");
                continue;
            }
            $email = "{$prefix}-approver@gmail.com";
            $user = User::query()->whereRaw('LOWER(email) = ?', [$email])->first();
            if ($user) {
                $rows[] = [$inst->name, $email, '(existing, unchanged)'];
                continue;
            }

            $login = $password ?: \Illuminate\Support\Str::password(16, symbols: false);
            $user = new User();
            $user->forceFill([
                'role_id'           => ZccScope::CC_ROLE,
                'zcc_id'            => $inst->id,
                'country_id'        => self::INDIA,
                'firstname'         => $code,
                'lastname'          => 'Approver',
                'full_name'         => "{$code} Approver",
                'account_name'      => "{$inst->name} ({$code})",
                'designation'       => 'Approving Officer',
                'city'              => $inst->headquarters,
                'email'             => $email,
                'email_verified_at' => now(),
                'password'          => Hash::make($login),
                'active'            => 1,
                'verified_status'   => 1,
                'created_at'        => now(),
            ])->save();
            $user->forceFill(['regno' => generateRegistrationNumber($user->id, ZccScope::CC_ROLE)])->save();

            DB::table('zonal_cultural_centres')->where('id', $inst->id)->whereNull('contact_email')
                ->update(['contact_email' => $email, 'contact_person' => "{$code} Approver", 'contact_designation' => 'Approving Officer', 'updated_at' => now()]);

            $rows[] = [$inst->name, $email, $login];
        }

        $this->command?->table(['Institution', 'Login email', 'Password'], $rows);
    }
}
