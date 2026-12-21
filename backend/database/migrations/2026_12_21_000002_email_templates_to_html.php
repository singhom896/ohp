<?php

use App\Support\EmailHtml;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Email templates are edited with CKEditor (HTML) from now on: turn the plain
 * texts loaded by 2026_12_21_000001 into HTML paragraphs (body and default).
 * SMS templates stay plain text.
 */
return new class extends Migration
{
    public function up(): void
    {
        foreach (DB::table('message_templates')->where('channel', 'email')->get(['id', 'body', 'default_body']) as $t) {
            $update = [];
            foreach (['body', 'default_body'] as $col) {
                if (! EmailHtml::isHtml((string) $t->{$col})) {
                    $update[$col] = EmailHtml::fromText((string) $t->{$col});
                }
            }
            if ($update) {
                DB::table('message_templates')->where('id', $t->id)->update($update);
            }
        }
    }

    public function down(): void
    {
        foreach (DB::table('message_templates')->where('channel', 'email')->get(['id', 'body', 'default_body']) as $t) {
            DB::table('message_templates')->where('id', $t->id)->update([
                'body' => EmailHtml::toText((string) $t->body),
                'default_body' => EmailHtml::toText((string) $t->default_body),
            ]);
        }
    }
};
