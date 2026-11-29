<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * One artist / group asked for by an opportunity ("+ Add Artist / Group").
 * art_form_ids: one or more top-level art forms; sub_art_form_ids: optional sub
 * categories of those (narrow individual artists); artist_type null = any type.
 */
class BookingRequirementSlot extends Model
{
    protected $fillable = [
        'requirement_id', 'position', 'art_form_ids', 'sub_art_form_ids', 'artist_type', 'sub_art_form_id', 'language_id', 'performers_needed',
    ];

    protected function casts(): array
    {
        return ['art_form_ids' => 'array', 'sub_art_form_ids' => 'array'];
    }

    public function requirement(): BelongsTo
    {
        return $this->belongsTo(BookingRequirement::class, 'requirement_id');
    }
}
