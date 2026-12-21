<?php

use App\Support\MessageTemplateDefaults;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Email & SMS templates managed by the Super Admin (Administration ->
 * Email & SMS Templates, module /message-templates). Filled with the texts of
 * Opportunity_Hub_Email_and_SMS_Templates.pdf (App\Support\MessageTemplateDefaults);
 * default_subject / default_body keep those texts for "Restore default".
 * Sent through App\Services\MessageTemplateService.
 */
return new class extends Migration
{
    private const ROLES = [1]; // Super Admin

    public function up(): void
    {
        if (! Schema::hasTable('message_templates')) {
            Schema::create('message_templates', function (Blueprint $t) {
                $t->id();
                $t->string('channel', 10);                    // email | sms
                $t->string('code', 80);                       // used by the code that sends it
                $t->unsignedSmallInteger('sr_no')->nullable(); // number in the approved template register
                $t->string('module_name', 100);
                $t->string('title', 200);                     // email: subject without the prefix; SMS: SMS type
                $t->string('subject', 255)->nullable();       // email only
                $t->text('body');
                $t->string('receiver', 255)->nullable();
                $t->jsonb('placeholders')->nullable();        // allowed [Placeholders]
                $t->string('default_subject', 255)->nullable();
                $t->text('default_body');
                $t->string('dlt_template_id', 50)->nullable(); // SMS: DLT template id (TRAI)
                $t->boolean('active')->default(true);
                $t->boolean('locked')->default(false);        // OTP: cannot be switched off
                $t->boolean('proposed')->default(false);      // feature marked "Proposed" in the register
                $t->unsignedBigInteger('updated_by')->nullable();
                $t->timestamps();
                $t->unique(['channel', 'code']);
                $t->index(['channel', 'module_name']);
            });
        }

        $now = now();
        // Default templates (keeps the Super Admin's edits when run again).
        MessageTemplateDefaults::sync();

        if (! DB::table('modules')->where('page_url', '/message-templates')->exists()) {
            $parent = DB::table('modules')->where('page_url', '/modules')->value('parent_id'); // Administration
            $moduleId = (int) DB::table('modules')->max('module_id') + 1;
            DB::table('modules')->insert([
                'module_id' => $moduleId, 'parent_id' => $parent, 'module_name' => 'Email & SMS Templates', 'page_url' => '/message-templates',
                'position' => (int) DB::table('modules')->where('parent_id', $parent)->max('position') + 1,
                'icon_name' => 'bi bi-envelope-paper', 'active' => 1, 'created_by' => 1,
                'created_at' => $now, 'updated_at' => $now,
            ]);
            foreach (self::ROLES as $roleId) {
                DB::table('permissions')->updateOrInsert(
                    ['role_id' => $roleId, 'module_id' => $moduleId],
                    ['can_view' => 1, 'can_create' => 0, 'can_edit' => 1, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
                );
            }
        }
    }

    public function down(): void
    {
        $moduleId = DB::table('modules')->where('page_url', '/message-templates')->value('module_id');
        if ($moduleId) {
            DB::table('permissions')->where('module_id', $moduleId)->delete();
            DB::table('modules')->where('module_id', $moduleId)->delete();
        }
        Schema::dropIfExists('message_templates');
    }
};
