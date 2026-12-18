<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * DPDP Phase 2: columns that hold encrypted personal data become TEXT (an
 * encrypted payload is ~200+ characters), and users get blind indexes:
 *   email_hash  unique  (login, OTP, password reset, duplicate checks)
 *   phone_hash  index   (mobile login / OTP; owned groups share their owner's mobile)
 * The unique index moves from users.email (random ciphertext) to email_hash.
 *
 * Then run: php artisan dpdp:encrypt-existing
 * To roll back: php artisan dpdp:encrypt-existing --decrypt, then migrate:rollback.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function ($t) {
            if (! Schema::hasColumn('users', 'email_hash')) {
                $t->string('email_hash', 64)->nullable();
            }
            if (! Schema::hasColumn('users', 'phone_hash')) {
                $t->string('phone_hash', 64)->nullable();
            }
        });

        DB::statement('DROP INDEX IF EXISTS users_email_unique');
        DB::statement('ALTER TABLE users
            ALTER COLUMN email TYPE text,
            ALTER COLUMN mobile TYPE text,
            ALTER COLUMN address TYPE text,
            ALTER COLUMN dob TYPE text USING dob::text,
            ALTER COLUMN gender TYPE text USING gender::text');
        DB::statement('CREATE UNIQUE INDEX IF NOT EXISTS users_email_hash_unique ON users (email_hash)');
        DB::statement('CREATE INDEX IF NOT EXISTS users_phone_hash_index ON users (phone_hash)');

        DB::statement('ALTER TABLE engagement_partner_profiles
            ALTER COLUMN contact_person TYPE text,
            ALTER COLUMN official_email TYPE text,
            ALTER COLUMN contact_number TYPE text,
            ALTER COLUMN document_no TYPE text,
            ALTER COLUMN address TYPE text');

        DB::statement('ALTER TABLE data_requests ALTER COLUMN fields TYPE text USING fields::text');
    }

    public function down(): void
    {
        // Only valid on decrypted data (php artisan dpdp:encrypt-existing --decrypt).
        DB::statement('ALTER TABLE data_requests ALTER COLUMN fields TYPE jsonb USING fields::jsonb');
        DB::statement('ALTER TABLE engagement_partner_profiles
            ALTER COLUMN contact_person TYPE varchar(150),
            ALTER COLUMN official_email TYPE varchar(191),
            ALTER COLUMN contact_number TYPE varchar(15),
            ALTER COLUMN document_no TYPE varchar(100),
            ALTER COLUMN address TYPE varchar(500)');
        DB::statement('DROP INDEX IF EXISTS users_email_hash_unique');
        DB::statement('DROP INDEX IF EXISTS users_phone_hash_index');
        DB::statement('ALTER TABLE users
            ALTER COLUMN email TYPE varchar(255),
            ALTER COLUMN mobile TYPE varchar(55),
            ALTER COLUMN address TYPE varchar(255),
            ALTER COLUMN dob TYPE date USING NULLIF(dob, \'\')::date,
            ALTER COLUMN gender TYPE integer USING NULLIF(gender, \'\')::integer');
        DB::statement('CREATE UNIQUE INDEX IF NOT EXISTS users_email_unique ON users (email)');
        Schema::table('users', fn ($t) => $t->dropColumn(['email_hash', 'phone_hash']));
    }
};
