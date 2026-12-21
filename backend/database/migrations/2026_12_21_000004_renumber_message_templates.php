<?php

use App\Support\MessageTemplateDefaults;
use Illuminate\Database\Migrations\Migration;

/** Sr. No. of the Email & SMS templates: 1, 2, 3 ... in order within each channel. */
return new class extends Migration
{
    public function up(): void
    {
        MessageTemplateDefaults::sync();
    }

    public function down(): void
    {
    }
};
