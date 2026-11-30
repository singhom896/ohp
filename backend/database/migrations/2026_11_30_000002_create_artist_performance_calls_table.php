<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** ZCC calls an artist for a performance (physical / online) before deciding on the registration. */
return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('artist_performance_calls')) {
            return;
        }
        Schema::create('artist_performance_calls', function (Blueprint $t) {
            $t->id();
            $t->unsignedBigInteger('user_id')->index();
            $t->string('mode', 10);                      // physical | online
            $t->dateTime('scheduled_at');
            $t->string('venue', 500)->nullable();         // physical
            $t->string('meeting_link', 2048)->nullable(); // online
            $t->text('instructions')->nullable();
            $t->string('status', 12)->default('scheduled'); // scheduled | completed | cancelled
            $t->text('remarks')->nullable();              // reviewer notes / cancellation reason
            $t->unsignedBigInteger('created_by')->nullable();
            $t->unsignedBigInteger('updated_by')->nullable();
            $t->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('artist_performance_calls');
    }
};
