<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Two-step login (2FA) per role, Dec 2026 (App\Services\TwoFactorService).
 *
 *  - roles.two_factor_login   1 = users of this role enter an OTP after their password.
 *                             Switched in Administration -> Role ("2FA (Login)" column).
 *                             Existing roles start on (2FA already applied to every login);
 *                             new roles start off.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasColumn('roles', 'two_factor_login')) {
            Schema::table('roles', function (Blueprint $t) {
                $t->boolean('two_factor_login')->default(false);
            });
            DB::table('roles')->update(['two_factor_login' => 1]);
        }
    }

    public function down(): void
    {
        Schema::table('roles', function (Blueprint $t) {
            $t->dropColumn('two_factor_login');
        });
    }
};
