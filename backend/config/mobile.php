<?php

/*
 * Mobile app API (routes/mobile.php) settings. The web portal does not read these.
 */
return [

    // Two-step login (2FA) in the mobile app. Off by default: the app signs in
    // with the password only. When true, users whose role has two-step login on
    // (Administration -> Role, roles.two_factor_login) get the same OTP step as
    // the web portal (App\Services\TwoFactorService; TWO_FACTOR_LOGIN_ENABLED
    // must be on as well).
    'two_factor_enabled' => (bool) env('MOBILE_2FA_ENABLED', false),

];
