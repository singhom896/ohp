<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Account Suspend / Revoke for Artists (5), Artist Groups (6), Artist Institutions (7)
 * and Engagement Partners (11). Kept apart from users.active (account activation)
 * and users.verified_status (registration review), so neither workflow changes.
 *
 * users.account_status: NULL = normal, 'suspended' (temporary, optional end date),
 * 'revoked' (registration cancelled). account_status_histories keeps every change.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            if (! Schema::hasColumn('users', 'account_status')) {
                $t->string('account_status', 20)->nullable()->index();
                $t->text('account_status_reason')->nullable();
                $t->date('account_status_until')->nullable();      // suspension end date (inclusive); NULL = until lifted
                $t->timestamp('account_status_at')->nullable();
                $t->unsignedBigInteger('account_status_by')->nullable();
            }
        });

        if (! Schema::hasTable('account_status_histories')) {
            Schema::create('account_status_histories', function (Blueprint $t) {
                $t->id();
                $t->unsignedBigInteger('user_id')->index();
                $t->string('action', 20);                      // suspended | reinstated | revoked | restored
                $t->string('old_status', 20)->nullable();
                $t->string('new_status', 20)->nullable();
                $t->text('reason')->nullable();
                $t->date('until')->nullable();
                $t->unsignedBigInteger('actor_id')->nullable();
                $t->unsignedSmallInteger('actor_role')->nullable();
                $t->timestamp('created_at')->useCurrent();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('account_status_histories');
        Schema::table('users', function (Blueprint $t) {
            if (Schema::hasColumn('users', 'account_status')) {
                $t->dropIndex(['account_status']);
                $t->dropColumn(['account_status', 'account_status_reason', 'account_status_until', 'account_status_at', 'account_status_by']);
            }
        });
    }
};
