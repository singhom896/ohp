<?php

use App\Support\MessageTemplateDefaults;
use Illuminate\Database\Migrations\Migration;

/**
 * Email & SMS Templates: keep only the emails the portal sends (and add the
 * portal emails the register did not list: login OTP, password reset link,
 * account setup link, account status, newsletter event). Texts the Super Admin
 * has edited are kept; their "Restore default" text is updated.
 */
return new class extends Migration
{
    public function up(): void
    {
        MessageTemplateDefaults::sync();
    }

    public function down(): void
    {
        // Removed templates are not brought back.
    }
};
