<?php

/*
|--------------------------------------------------------------------------
| Digital Personal Data Protection Act 2023 / DPDP Rules 2025
|--------------------------------------------------------------------------
| Settings for KYC document access, response masking, consent logging and
| data principal requests. See App\Support\KycStorage, App\Support\Pii and
| App\Services\ConsentService.
*/

return [

    // Version of the privacy notice users consent to. Stored on every
    // user_consents row; raise it when the Privacy Policy changes.
    'notice_version' => env('DPDP_NOTICE_VERSION') ?: env('POLICY_VERSION', '1.0'),

    // Roles that verify artists / partners and may see unmasked personal data
    // and open KYC documents: Super Admin, Admin, Zonal Cultural Centre.
    // Every other console role (e.g. Ministry) gets masked values.
    'verifier_roles' => array_map('intval', array_filter(explode(',', (string) env('DPDP_VERIFIER_ROLES', '1,2,8,12')))),

    // Minutes a signed KYC document link stays valid.
    'kyc_url_ttl' => (int) env('DPDP_KYC_URL_TTL', 15),

    // Only artists who gave the optional "show in public directory" consent
    // (public_profile) are listed on the public website directory.
    'directory_requires_consent' => (bool) env('DPDP_DIRECTORY_REQUIRES_CONSENT', true),

    // Consent / audit rows are never deleted before this many days (1 year minimum).
    'consent_retention_days' => max(365, (int) env('DPDP_CONSENT_RETENTION_DAYS', 365)),

    // Internal target (days) for closing a correction / erasure request; older open requests show as overdue.
    'request_due_days' => (int) env('DPDP_REQUEST_DUE_DAYS', 30),

    // Key of the blind indexes (users.email_hash / phone_hash). Defaults to APP_KEY; once set,
    // never change it without re-running php artisan dpdp:encrypt-existing --rehash.
    'hash_key' => env('DPDP_HASH_KEY'),

    // Purpose codes written to user_consents.purpose_code.
    'purposes' => [
        'terms'            => 'Terms & Conditions accepted',
        'privacy_notice'   => 'Personal data processing as described in the Privacy Policy',
        'accuracy'         => 'Declaration that the information submitted is accurate',
        'authorisation'    => 'Authorised to manage the organisation account',
        'public_directory' => 'Show the verified profile in the public artist directory',
    ],
];
