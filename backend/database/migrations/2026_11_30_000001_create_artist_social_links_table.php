<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Artist / Group / Organisation profiles: social media links (same shape as artist_portfolio_links). */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('artist_social_links')) {
            return;
        }
        Schema::create('artist_social_links', function (Blueprint $t) {
            $t->id();
            $t->unsignedBigInteger('registration_type'); // role id: 5 individual, 6 group, 7 organisation
            $t->unsignedBigInteger('registration_id');   // id in the detail table of that type
            $t->string('social_link', 2048);
            $t->timestamps();
            $t->index(['registration_type', 'registration_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('artist_social_links');
    }
};
