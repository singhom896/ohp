<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use LogicException;

/**
 * DPDP consent audit log (append-only). A withdrawal is a new row with
 * is_granted = false, never an update. See App\Services\ConsentService.
 */
class UserConsent extends Model
{
    protected $table = 'user_consents';

    protected $fillable = [
        'user_id', 'role', 'purpose_code', 'notice_version', 'is_granted', 'source', 'ip_address', 'user_agent',
    ];

    protected $casts = [
        'is_granted' => 'boolean',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    protected static function booted(): void
    {
        static::updating(fn () => throw new LogicException('user_consents is an append-only audit log.'));
        static::deleting(fn () => throw new LogicException('user_consents is an append-only audit log.'));
    }
}
