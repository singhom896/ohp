<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Email / SMS template edited by the Super Admin (Administration -> Email & SMS
 * Templates). Sent through App\Services\MessageTemplateService.
 */
class MessageTemplate extends Model
{
    public const CHANNELS = ['email', 'sms'];

    protected $fillable = ['subject', 'body', 'dlt_template_id', 'active', 'updated_by'];

    protected $casts = [
        'placeholders' => 'array',
        'active' => 'boolean',
        'locked' => 'boolean',
        'proposed' => 'boolean',
        'sr_no' => 'integer',
    ];
}
