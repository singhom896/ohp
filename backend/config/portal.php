<?php

/*
|--------------------------------------------------------------------------
| Portal settings: names, limits and timings
|--------------------------------------------------------------------------
| Every value comes from backend/.env; the second argument is the default used
| when the key is missing. After a change run: php artisan config:cache
|
| The website reads the limits it shows from the API, so they are set only here.
| The names are also in frontend/.env.local (NEXT_PUBLIC_SITE_NAME ...): keep both the same.
*/

$int = static fn (string $key, int $default, int $min = 1): int => max($min, (int) env($key, $default));

return [
    // Shown in emails, SMS and messages.
    'name'       => env('PORTAL_NAME', 'Opportunity Hub'),
    'tagline'    => env('PORTAL_TAGLINE', 'For Indian Artists'),
    'ministry'   => env('PORTAL_MINISTRY', 'Ministry of Culture'),
    'government' => env('PORTAL_GOVERNMENT', 'Government of India'),

    // First password of accounts created in User Management. Empty = a random one per
    // account; the user then sets a password with "Forgot password".
    'default_user_password' => (string) env('DEFAULT_USER_PASSWORD', ''),

    // Institution approver logins (InstitutionApproverSeeder). Empty = random.
    'institution_approver_password' => (string) env('INSTITUTION_APPROVER_PASSWORD', ''),

    'otp' => [
        'minutes'        => $int('OTP_VALID_MINUTES', 10),
        'resend_seconds' => $int('OTP_RESEND_SECONDS', 60),
        'max_attempts'   => $int('OTP_MAX_ATTEMPTS', 5),
        'token_minutes'  => $int('OTP_TOKEN_MINUTES', 30),      // verified OTP stays valid for the form
        'login_minutes'  => $int('TWO_FACTOR_VALID_MINUTES', 10), // two-step login challenge
        'login_sends'    => $int('TWO_FACTOR_MAX_SENDS', 5),
    ],

    'captcha' => [
        'length'  => min(8, $int('CAPTCHA_LENGTH', 5, 3)),
        'seconds' => $int('CAPTCHA_VALID_SECONDS', 300, 30),
    ],

    'registration' => [
        'max_rejections' => $int('REGISTRATION_MAX_REJECTIONS', 3), // then blocked permanently
        'lock_months'    => $int('REGISTRATION_LOCK_MONTHS', 6),    // after each rejection
    ],

    'profile' => [
        'max_links'        => $int('PROFILE_MAX_LINKS', 10),
        'max_awards'       => $int('PROFILE_MAX_AWARDS', 10),
        'max_social_links' => $int('PROFILE_MAX_SOCIAL_LINKS', 15),
        'max_groups'       => $int('ARTIST_MAX_GROUPS', 5),
    ],

    'booking' => [
        'max_slots'            => $int('BOOKING_MAX_ARTIST_ROWS', 10),
        'max_selected_artists' => $int('BOOKING_MAX_SELECTED_ARTISTS', 5), // "Invite only"
        'feedback_days'        => $int('BOOKING_FEEDBACK_DAYS', 3),        // then completed automatically
        'calendar_months'      => $int('CALENDAR_MONTHS_AHEAD', 3),
    ],

    'newsletter' => [
        'token_hours'    => $int('NEWSLETTER_TOKEN_HOURS', 48),
        'resend_seconds' => $int('NEWSLETTER_RESEND_SECONDS', 120),
    ],

];
