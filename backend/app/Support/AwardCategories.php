<?php

namespace App\Support;

/** Categories of the Artist Awards master (art_award_masters.category). Same list: frontend/lib/awards.ts. */
final class AwardCategories
{
    public const OTHER = 'State & Other Awards';

    public const ALL = ['Akademi Awards', 'Civilian Awards', 'National Awards', self::OTHER];

    /** For an "in:" rule. */
    public const CSV = 'Akademi Awards,Civilian Awards,National Awards,'.self::OTHER;
}
