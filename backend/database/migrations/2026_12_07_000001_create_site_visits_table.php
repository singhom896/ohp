<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Website visitor counter (footer "Visitors"), Dec 2026.
 *
 *  - site_visits   one row per day; `hits` = visits that day.
 *                  The footer shows SUM(hits). A browser counts once per
 *                  session (the Next.js footer remembers it in sessionStorage).
 */
return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('site_visits')) {
            Schema::create('site_visits', function (Blueprint $t) {
                $t->id();
                $t->date('visited_on')->unique();
                $t->unsignedBigInteger('hits')->default(0);
                $t->timestamps();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('site_visits');
    }
};
