<?php

namespace App\Support;

use Illuminate\Http\Request;

/**
 * Social media links added one by one ("Add Social Media" -> platform -> handle
 * or link), shared by Engagement Partners (engagement_partner_profiles.social_links)
 * and artists (artist_social_links.platform + social_link). Mirrors
 * frontend/lib/social.ts.
 *
 * A link is ['platform' => key, 'value' => '@handle' or 'https://...'].
 */
class SocialLinks
{
    /** key => [label, allowed hosts (empty = any), handle (@name) accepted, profile URL for a handle]. */
    public const PLATFORMS = [
        'facebook'   => ['Facebook', ['facebook.com', 'fb.com', 'fb.me'], true, 'https://www.facebook.com/{h}'],
        'instagram'  => ['Instagram', ['instagram.com', 'instagr.am'], true, 'https://www.instagram.com/{h}'],
        'twitter'    => ['X (Twitter)', ['x.com', 'twitter.com'], true, 'https://x.com/{h}'],
        'youtube'    => ['YouTube', ['youtube.com', 'youtu.be'], true, 'https://www.youtube.com/@{h}'],
        'linkedin'   => ['LinkedIn', ['linkedin.com', 'lnkd.in'], true, 'https://www.linkedin.com/in/{h}'],
        'threads'    => ['Threads', ['threads.net', 'threads.com'], true, 'https://www.threads.net/@{h}'],
        'whatsapp'   => ['WhatsApp', ['wa.me', 'whatsapp.com'], false, null],
        'telegram'   => ['Telegram', ['t.me', 'telegram.me'], true, 'https://t.me/{h}'],
        'pinterest'  => ['Pinterest', ['pinterest.com', 'pinterest.co.in', 'pin.it'], true, 'https://www.pinterest.com/{h}'],
        'snapchat'   => ['Snapchat', ['snapchat.com'], true, 'https://www.snapchat.com/add/{h}'],
        'spotify'    => ['Spotify', ['spotify.com', 'spotify.link'], false, null],
        'soundcloud' => ['SoundCloud', ['soundcloud.com'], true, 'https://soundcloud.com/{h}'],
        'vimeo'      => ['Vimeo', ['vimeo.com'], true, 'https://vimeo.com/{h}'],
        'other'      => ['Other', [], false, null],
    ];

    private const HANDLE = '/^@?[A-Za-z0-9._-]{1,100}$/';

    /** Validation rules for a social_links field ([{platform, value}, ...]). */
    public static function rules(string $field = 'social_links'): array
    {
        return [
            $field                => ['nullable', 'array', 'max:'.config('portal.profile.max_social_links')],
            "$field.*"            => ['array'],
            "$field.*.platform"   => ['nullable', 'string'],
            "$field.*.value"      => ['nullable', 'string', 'max:255', self::rule($field)],
        ];
    }

    public static function messages(string $field = 'social_links'): array
    {
        return ["$field.max" => 'You can add up to '.config('portal.profile.max_social_links').' social media links.'];
    }

    /**
     * The forms send social_links as a JSON string (it travels inside multipart
     * form data); turn it into an array before validation.
     */
    public static function prepare(Request $request, string $field = 'social_links'): void
    {
        $raw = $request->input($field);
        if (is_string($raw)) {
            $decoded = json_decode($raw, true);
            $request->merge([$field => is_array($decoded) ? array_values($decoded) : []]);
        }
    }

    /** Checks one {field}.{i}.value against the platform picked in the same row. */
    private static function rule(string $field): \Closure
    {
        return function (string $attr, $value, \Closure $fail) use ($field) {
            $value = trim((string) $value);
            if ($value === '') {
                return; // blank rows are skipped on save
            }
            $platform = (string) request()->input(str_replace('.value', '.platform', $attr));
            if (! isset(self::PLATFORMS[$platform])) {
                $fail('Please select the social media platform.');

                return;
            }
            [$label, $hosts, $handle] = self::PLATFORMS[$platform];

            // Each platform once ("other" may repeat): an earlier filled row with the same platform wins.
            $index = (int) explode('.', $attr)[1];
            if ($platform !== 'other' && collect(array_slice((array) request()->input($field, []), 0, $index))
                ->contains(fn ($r) => ($r['platform'] ?? '') === $platform && trim((string) ($r['value'] ?? '')) !== '')) {
                $fail("{$label} is already added.");

                return;
            }
            if ($handle && preg_match(self::HANDLE, $value)) {
                return;
            }
            if (! self::onHosts($value, $hosts)) {
                $fail(match (true) {
                    $platform === 'other' => 'Enter a full link starting with https://.',
                    $handle => "Enter your {$label} handle (e.g. @name) or your {$label} link starting with https://.",
                    default => "Enter a {$label} link starting with https://.",
                });
            }
        };
    }

    private static function onHosts(string $url, array $hosts): bool
    {
        $host = strtolower((string) parse_url($url, PHP_URL_HOST));
        $scheme = strtolower((string) parse_url($url, PHP_URL_SCHEME));

        return in_array($scheme, ['http', 'https'], true) && str_contains($host, '.')
            && ($hosts === [] || collect($hosts)->contains(fn ($h) => $host === $h || str_ends_with($host, ".{$h}")));
    }

    /**
     * Clean list as saved: [{platform, value}, ...], blank / unknown rows dropped.
     * Also accepts the older plain URL strings (platform taken from the host).
     */
    public static function normalize(mixed $links): array
    {
        return collect((array) $links)->map(function ($r) {
            if (is_string($r)) {
                return ['platform' => self::detect($r), 'value' => trim($r)];
            }

            return ['platform' => (string) ($r['platform'] ?? ''), 'value' => trim((string) ($r['value'] ?? ''))];
        })->filter(fn ($r) => $r['value'] !== '' && isset(self::PLATFORMS[$r['platform']]))->values()->all();
    }

    /** Platform of a plain URL (older data), "other" when not recognised. */
    public static function detect(string $url): string
    {
        foreach (self::PLATFORMS as $key => [, $hosts]) {
            if ($hosts && self::onHosts(trim($url), $hosts)) {
                return $key;
            }
        }

        return 'other';
    }

    public static function label(string $platform): string
    {
        return self::PLATFORMS[$platform][0] ?? 'Link';
    }

    /** A clickable URL for a link: the link itself, or the platform profile URL of a handle. */
    public static function url(array $link): ?string
    {
        $value = trim((string) ($link['value'] ?? ''));
        if (preg_match('#^https?://#i', $value)) {
            return $value;
        }
        $template = self::PLATFORMS[$link['platform'] ?? ''][3] ?? null;

        return $template && preg_match(self::HANDLE, $value) ? str_replace('{h}', ltrim($value, '@'), $template) : null;
    }

    /** "Facebook: @name" lines, for comparisons and history. */
    public static function display(mixed $links): string
    {
        return collect(self::normalize($links))->map(fn ($r) => self::label($r['platform']).': '.$r['value'])->implode("\n");
    }
}
