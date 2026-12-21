<?php

namespace App\Models;

use App\Support\SocialLinks;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Http\Request;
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
        'Resident Welfare Association (RWA)',
        'Individual',
        'Other',
    ];

    /** Profile fields that must be filled before the partner can post opportunities. */
    public const REQUIRED = [
        'organisation_name', 'partner_type', 'contact_person', 'description', 'address', 'state_id', 'district_id',
        'city', 'pincode', 'official_email', 'contact_number',
        // Supporting document (Update Profile only, after login).
        'document_name', 'document_no', 'document_path',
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
        ] + SocialLinks::rules(); // social media, added one by one: [{platform, value}, ...]
    }

    /**
     * Supporting document: Update Profile only (not asked at registration).
     * $final ("Save Profile"): name, number and file are required; the file only
     * when none is on record yet ($hasFile) or the saved one is being removed.
     */
    public static function documentRules(bool $final, bool $hasFile): array
    {
        $req = $final ? 'required' : 'nullable';

        return [
            'document_name' => [$req, 'string', 'max:150'],
            'document_no'   => [$req, 'string', 'max:100', 'regex:/^[A-Za-z0-9][A-Za-z0-9\/.\- ]*$/'],
            'document'      => [$final && ! $hasFile ? 'required' : 'nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
        ];
    }

    /** The form sends social_links as a JSON string; turn it into an array before validation. */
    public static function prepareSocialInput(Request $request): void
    {
        SocialLinks::prepare($request);
    }

    /** social_links as saved: [{platform, value}, ...], blank rows dropped (SocialLinks). */
    public static function socialValues(array $data): array
    {
        return ['social_links' => SocialLinks::normalize($data['social_links'] ?? []) ?: null];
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
        'document_name.required'  => 'Please enter the document name.',
        'document_no.required'    => 'Please enter the document number.',
        'document_no.regex'       => 'Document number can only contain letters, numbers, spaces, / . and -.',
        'document.required'       => 'Please upload the supporting document.',
        'document.mimes'          => 'The document must be a PDF, JPG or PNG file.',
        'document.max'            => 'The document may not be larger than 5 MB.',
        'social_links.max'        => 'You can add up to :max social media links.',
    ];

    /**
     * Stores an organisation logo (public_uploads/partners) or, with $private,
     * the supporting (KYC) document on the private disk (DPDP).
     */
    public static function storeUpload(UploadedFile $file, bool $private = false): string
    {
        return $private
            ? \App\Support\KycStorage::store($file, 'partner-documents')
            : $file->store('partners', 'public_uploads');
    }

    protected $fillable = [
        'user_id', 'organisation_name', 'partner_type', 'contact_person', 'designation', 'description', 'address',
        'state_id', 'district_id', 'city', 'pincode', 'official_email', 'contact_number', 'website',
        'social_links', 'logo_path',
        'document_path', 'document_name', 'document_no', 'completed_at', 'verified_at', 'verified_by',
    ];

    protected function casts(): array
    {
        return ['completed_at' => 'datetime', 'verified_at' => 'datetime', 'social_links' => 'array'];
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
