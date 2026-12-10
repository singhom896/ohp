<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * An opportunity (event requirement) posted by an Engagement Partner (role 11).
 * Requirements posted earlier by role 7 accounts are kept as history.
 */
class BookingRequirement extends Model
{
    public const STATUS_DRAFT = 'draft';
    public const STATUS_OPEN = 'open';
    public const STATUS_BOOKED = 'booked';
    public const STATUS_CLOSED = 'closed';
    public const STATUS_CANCELLED = 'cancelled';

    public const STATUS_LABELS = [
        'draft' => 'Draft', 'open' => 'Open', 'booked' => 'Booked', 'closed' => 'Closed', 'cancelled' => 'Cancelled',
    ];

    public const SCOPES = ['district' => 'Same district', 'state' => 'Same State / UT', 'india' => 'All India'];

    /** public: matching artists are notified and it is listed publicly; invite_only: only invited artists see it. */
    public const VISIBILITY = ['public' => 'Public – notify matching artists', 'invite_only' => 'Invite only – artists I send requests to'];

    /** Invite only: preferred artists picked in the form (sent the request on publish). */
    public const MAX_SELECTED_ARTISTS = 5;

    /** @return int[] */
    public function selectedArtistIds(): array
    {
        return array_values(array_unique(array_filter(array_map('intval', explode(',', (string) $this->selected_artist_ids)))));
    }

    protected $fillable = [
        'reference', 'organisation_id', 'title', 'programme_type', 'art_form_id', 'sub_art_form_id', 'artist_type',
        'language_id', 'performers_needed', 'event_date', 'event_end_date', 'event_time', 'end_time', 'duration', 'venue', 'venue_map_url', 'city',
        'state_id', 'district_id', 'match_scope', 'visibility', 'selected_artist_ids', 'audience_size', 'budget', 'description', 'technical_requirements',
        'artist_requirements', 'additional_instructions',
        'respond_by', 'contact_name', 'contact_mobile', 'contact_email', 'status', 'published_at', 'closed_at',
        'close_reason', 'closed_by',
    ];

    protected function casts(): array
    {
        return [
            'event_date' => 'date', 'event_end_date' => 'date', 'respond_by' => 'date',
            'contact_email_verified_at' => 'datetime', 'contact_mobile_verified_at' => 'datetime',
            'published_at' => 'datetime', 'closed_at' => 'datetime',
        ];
    }

    public function organisation(): BelongsTo
    {
        return $this->belongsTo(User::class, 'organisation_id');
    }

    public function matches(): HasMany
    {
        return $this->hasMany(BookingMatch::class, 'requirement_id');
    }

    /** Artists / groups asked for (one or more rows, each with one or more art forms). */
    public function slots(): HasMany
    {
        return $this->hasMany(BookingRequirementSlot::class, 'requirement_id')->orderBy('position')->orderBy('id');
    }

    /** Opportunities that ask for this art form in any row. */
    public function scopeWithArtForm($q, int $artFormId, string $column = 'booking_requirements.id')
    {
        return $q->whereExists(fn ($s) => $s->from('booking_requirement_slots as bs')->whereColumn('bs.requirement_id', $column)
            ->whereRaw('bs.art_form_ids @> ?::jsonb', [json_encode([$artFormId])]));
    }

    /** Open or booked (more artists can still be booked) and the event has not passed. */
    public function isLive(): bool
    {
        return in_array($this->status, [self::STATUS_OPEN, self::STATUS_BOOKED], true)
            && $this->event_date && $this->event_date->endOfDay()->isFuture();
    }
}
