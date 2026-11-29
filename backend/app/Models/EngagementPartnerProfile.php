<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Http\UploadedFile;

/** Organisation profile of an Engagement Partner account (role 11). */
class EngagementPartnerProfile extends Model
{
    public const ROLE = 11;

    /** Engagement Partner types (registration + profile). */
    public const TYPES = [
        'Hotel / Hospitality',
        'Wedding Organiser',
        'Event Organiser',
        'Festival Organiser',
        'Corporate',
        'Cultural Institution',
        'Government Department',
    ];

    /** Profile fields that must be filled before the partner can post opportunities. */
    public const REQUIRED = [
        'organisation_name', 'partner_type', 'contact_person', 'description', 'address', 'state_id', 'district_id',
        'city', 'pincode', 'official_email', 'contact_number',
    ];

    /**
     * Organisation fields beyond name / type / location, shared by registration
     * and Update Profile so both apply the same rules.
     * $final: every required field must be filled (registration / "Save Profile").
     */
    public static function organisationRules(bool $final = true): array
    {
        $req = $final ? 'required' : 'nullable';

        return [
            'description'    => [$req, 'string', 'max:3000'],
            'address'        => [$req, 'string', 'max:500'],
            'official_email' => [$req, 'email:rfc', 'max:191'],
            'contact_number' => [$req, 'regex:/^[6-9][0-9]{9}$/'],
            'website'        => ['nullable', 'url:http,https', 'max:255'],
            'logo'           => ['nullable', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
            'document'       => ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
            'document_name'  => ['nullable', 'string', 'max:150'],
        ] + array_map(fn ($rule) => ['nullable', 'string', 'max:255', $rule], self::socialRules());
    }

    /**
     * Optional social media links: field => [label, allowed hosts]. Each takes a
     * handle (@name) or a full URL on one of that platform's hosts.
     */
    public const SOCIAL = [
        'facebook'  => ['Facebook', ['facebook.com', 'fb.com', 'fb.me']],
        'instagram' => ['Instagram', ['instagram.com', 'instagr.am']],
        'twitter'   => ['X (Twitter)', ['x.com', 'twitter.com']],
        'youtube'   => ['YouTube', ['youtube.com', 'youtu.be']],
    ];

    /** @return array<string, \Closure> one validation rule per social field */
    private static function socialRules(): array
    {
        $rules = [];
        foreach (self::SOCIAL as $field => [$label, $hosts]) {
            $rules[$field] = function (string $attr, $value, \Closure $fail) use ($label, $hosts) {
                $value = trim((string) $value);
                if (preg_match('/^@?[A-Za-z0-9._-]{1,100}$/', $value)) {
                    return; // handle
                }
                $host = strtolower((string) parse_url($value, PHP_URL_HOST));
                $scheme = strtolower((string) parse_url($value, PHP_URL_SCHEME));
                $ok = in_array($scheme, ['http', 'https'], true) && collect($hosts)
                    ->contains(fn ($h) => $host === $h || str_ends_with($host, ".{$h}"));
                if (! $ok) {
                    $fail("Enter your {$label} handle (e.g. @name) or a {$label} link starting with https://.");
                }
            };
        }

        return $rules;
    }

    /** Values for the social fields as saved: trimmed, blank -> null. */
    public static function socialValues(array $data): array
    {
        return collect(array_keys(self::SOCIAL))
            ->mapWithKeys(fn ($f) => [$f => trim((string) ($data[$f] ?? '')) ?: null])->all();
    }

    public const MESSAGES = [
        'description.required'    => 'Please enter the organisation description.',
        'address.required'        => 'Please enter the registered address.',
        'official_email.required' => 'Please enter the official email.',
        'official_email.email'    => 'Please enter a valid official email.',
        'contact_number.required' => 'Please enter the contact number.',
        'contact_number.regex'    => 'Enter a valid 10-digit Indian mobile number.',
        'website.url'             => 'Enter a valid website address starting with http:// or https://.',
        'logo.image'              => 'The logo must be a JPG, PNG or WebP image.',
        'logo.mimes'              => 'The logo must be a JPG, PNG or WebP image.',
        'logo.max'                => 'The logo may not be larger than 2 MB.',
        'document.mimes'          => 'The document must be a PDF, JPG or PNG file.',
        'document.max'            => 'The document may not be larger than 5 MB.',
    ];

    /** Stores an organisation logo / document upload (public_uploads/partners). */
    public static function storeUpload(UploadedFile $file): string
    {
        return $file->store('partners', 'public_uploads');
    }

    protected $fillable = [
        'user_id', 'organisation_name', 'partner_type', 'contact_person', 'designation', 'description', 'address',
        'state_id', 'district_id', 'city', 'pincode', 'official_email', 'contact_number', 'website',
        'facebook', 'instagram', 'twitter', 'youtube', 'logo_path',
        'document_path', 'document_name', 'completed_at', 'verified_at', 'verified_by',
    ];

    protected function casts(): array
    {
        return ['completed_at' => 'datetime', 'verified_at' => 'datetime'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** Share of profile fields filled (required + logo + website), 0-100. */
    public function completion(): int
    {
        $fields = [...self::REQUIRED, 'designation', 'website', 'logo_path'];
        $filled = collect($fields)->filter(fn ($f) => filled($this->{$f}))->count();

        return (int) round($filled * 100 / count($fields));
    }

    public function isComplete(): bool
    {
        return collect(self::REQUIRED)->every(fn ($f) => filled($this->{$f}));
    }
}
