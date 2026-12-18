<?php

use App\Http\Controllers\Mobile\V1\Artist\ArtistController;
use App\Http\Controllers\Mobile\V1\Artist\OpportunityController as ArtistOpportunityController;
use App\Http\Controllers\Mobile\V1\Artist\ResourceController as ArtistResourceController;
use App\Http\Controllers\Mobile\V1\Auth\AuthController;
use App\Http\Controllers\Mobile\V1\Auth\SignUpController;
use App\Http\Controllers\Mobile\V1\Common\AccountController;
use App\Http\Controllers\Mobile\V1\Common\MenuController;
use App\Http\Controllers\Mobile\V1\Common\NotificationController;
use App\Http\Controllers\Mobile\V1\Console;
use App\Http\Controllers\Mobile\V1\Partner\PartnerController;
use App\Http\Controllers\Mobile\V1\Partner\RequirementController;
use App\Http\Controllers\Mobile\V1\Public\PublicController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| OHP Mobile App API  (/api/mobile/v1, loaded by MobileApiServiceProvider)
|--------------------------------------------------------------------------
| Separate from routes/api.php (the Next.js web API). Same JWT guard and
| module permissions: `jwt` authenticates, `api.permission:<page_url>,<action>`
| checks the role's rights on the web module the screen belongs to.
*/

$perm = fn (string $module, string $action = 'view') => "api.permission:{$module},{$action}";

Route::get('captcha', [AuthController::class, 'captcha'])->middleware('throttle:30,1');

// ---- Public (no login) ------------------------------------------------------
Route::prefix('public')->middleware('throttle:240,1')->controller(PublicController::class)->group(function () {
    Route::get('home', 'home');
    Route::get('artists', 'artists');
    Route::get('artists/{id}', 'artist')->whereNumber('id');
    Route::get('art-forms', 'artForms');
    Route::get('events', 'events');
    Route::get('events/{id}', 'event')->whereNumber('id');
    Route::get('events/posted/{id}', 'postedEvent')->whereNumber('id');
    Route::get('opportunities', 'opportunities');
    Route::get('opportunities/{id}', 'opportunity')->whereNumber('id');
    Route::get('documents', 'documents');
    Route::get('media', 'media');
    Route::get('gallery', 'gallery');
    Route::get('pages/{slug}', 'page')->where('slug', '[a-z0-9-]+');
    Route::get('announcements', 'announcements');
    Route::get('announcements/{id}', 'announcement')->whereNumber('id');
    Route::get('workshops', 'workshops');
});

// ---- Authentication -----------------------------------------------------------
Route::prefix('auth')->controller(SignUpController::class)->group(function () {
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('register', 'register');
        Route::post('forgot-password', 'forgotPassword');
        Route::post('reset-password', 'resetPassword');
    });
    Route::get('registration-options', 'options')->middleware('throttle:60,1');
    Route::post('otp/{channel}/send', 'sendOtp')->whereIn('channel', ['email', 'mobile'])->middleware('throttle:6,1');
    Route::post('otp/{channel}/verify', 'verifyOtp')->whereIn('channel', ['email', 'mobile'])->middleware('throttle:20,1');
});

Route::prefix('auth')->controller(AuthController::class)->group(function () {
    Route::post('login', 'login')->middleware('throttle:10,1');
    Route::post('login/two-factor', 'twoFactorVerify')->middleware('throttle:10,1');
    Route::post('login/two-factor/resend', 'twoFactorResend')->middleware('throttle:6,1');
    Route::post('refresh', 'refresh')->middleware('throttle:30,1');

    Route::middleware('jwt')->group(function () {
        Route::get('me', 'me');
        Route::post('logout', 'logout');
        Route::put('password', 'password')->middleware('throttle:10,1');
    });
});

Route::middleware(['jwt', 'throttle:240,1'])->group(function () use ($perm) {

    // ---- Everyone signed in ----------------------------------------------------
    Route::get('menu', [MenuController::class, 'index']);
    Route::get('account', [AccountController::class, 'show']);
    Route::put('account', [AccountController::class, 'update'])->middleware('throttle:20,1');

    // DPDP: Privacy & Data Settings (same API as the web: App\Http\Controllers\Api\V1\PrivacyController).
    Route::prefix('privacy')->group(function () {
        Route::get('/', [\App\Http\Controllers\Api\V1\PrivacyController::class, 'show']);
        Route::post('directory', [\App\Http\Controllers\Api\V1\PrivacyController::class, 'directory']);
        Route::post('requests', [\App\Http\Controllers\Api\V1\PrivacyController::class, 'storeRequest']);
        Route::post('requests/{id}/withdraw', [\App\Http\Controllers\Api\V1\PrivacyController::class, 'withdraw'])->whereNumber('id');
    });

    Route::prefix('notifications')->controller(NotificationController::class)->group(function () {
        Route::get('/', 'index');
        Route::get('count', 'count');
        Route::post('{id}/read', 'read')->whereNumber('id');
        Route::post('read-all', 'readAll');
    });

    // ---- Artist / Group / Organisation (roles 5, 6, 7) -------------------------
    Route::prefix('artist')->group(function () use ($perm) {
        Route::controller(ArtistController::class)->group(function () use ($perm) {
            Route::get('dashboard', 'dashboard')->middleware($perm('/dashboard'));
            Route::get('application', 'application');
            Route::get('application/details', 'details');
            Route::get('application/history', 'history');
            Route::get('profile', 'profile');
            Route::post('profile', 'updateProfile')->middleware('throttle:30,1');
            Route::get('registration-card', 'card')->middleware($perm('/registration-card'));
            Route::get('group-members', 'members')->middleware($perm('/group-members'));
            Route::get('group-members/lookup', 'lookupMember')->middleware([$perm('/group-members', 'create'), 'throttle:30,1']);
            Route::post('group-members', 'addMember')->middleware([$perm('/group-members', 'create'), 'throttle:30,1']);
            Route::delete('group-members/{artistId}', 'removeMember')->whereNumber('artistId')->middleware($perm('/group-members', 'delete'));
        });
        Route::controller(ArtistOpportunityController::class)->group(function () use ($perm) {
            Route::get('opportunities', 'index')->middleware($perm('/opportunities'));
            Route::get('opportunities/{id}', 'show')->whereNumber('id')->middleware($perm('/opportunities'));
            Route::post('opportunities/{id}/interest', 'interest')->whereNumber('id')->middleware([$perm('/opportunities', 'edit'), 'throttle:30,1']);
            Route::post('opportunities/{id}/save', 'save')->whereNumber('id')->middleware([$perm('/opportunities', 'edit'), 'throttle:60,1']);
            Route::post('opportunities/{id}/feedback', 'feedback')->whereNumber('id')->middleware([$perm('/opportunities', 'edit'), 'throttle:30,1']);
            Route::get('calendar', 'calendar')->middleware($perm('/calendar'));
            Route::put('calendar', 'updateCalendar')->middleware([$perm('/calendar', 'edit'), 'throttle:60,1']);
        });
        Route::get('workshops', [ArtistResourceController::class, 'workshops'])->middleware($perm('/upcoming-workshops'));
        Route::get('art-centres', [ArtistResourceController::class, 'centres'])->middleware($perm('/performance-centres'));
    });

    // ---- Engagement Partner (role 11) ------------------------------------------
    Route::prefix('partner')->group(function () use ($perm) {
        Route::controller(PartnerController::class)->group(function () use ($perm) {
            Route::get('dashboard', 'dashboard')->middleware($perm('/dashboard'));
            Route::get('profile', 'profile');
            Route::post('profile', 'updateProfile')->middleware('throttle:30,1');
            Route::get('artists', 'artists')->middleware($perm('/requirements'));
            Route::get('artists/{id}', 'artist')->whereNumber('id')->middleware($perm('/requirements'));
            Route::get('artists/{id}/calendar', 'artistCalendar')->whereNumber('id')->middleware($perm('/requirements'));
            Route::get('shortlist', 'shortlist')->middleware($perm('/shortlist'));
            Route::post('shortlist', 'addToShortlist')->middleware($perm('/shortlist', 'edit'));
            Route::delete('shortlist/{artistId}', 'removeFromShortlist')->whereNumber('artistId')->middleware($perm('/shortlist', 'delete'));
            Route::get('engagements', 'engagements')->middleware($perm('/engagements'));
            Route::get('bookings', 'bookings')->middleware($perm('/partner-bookings'));
            Route::get('reports', 'reports')->middleware($perm('/dashboard'));
        });
        Route::prefix('requirements')->controller(RequirementController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/requirements'));
            Route::get('options', 'options')->middleware($perm('/requirements', 'create|edit'));
            Route::post('match-count', 'matchCount')->middleware([$perm('/requirements', 'create|edit'), 'throttle:60,1']);
            Route::post('otp/{channel}/send', 'sendOtp')->whereIn('channel', ['email', 'mobile'])->middleware([$perm('/requirements', 'create|edit'), 'throttle:6,1']);
            Route::post('otp/{channel}/verify', 'verifyOtp')->whereIn('channel', ['email', 'mobile'])->middleware([$perm('/requirements', 'create|edit'), 'throttle:20,1']);
            Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('/requirements'));
            Route::post('/', 'store')->middleware([$perm('/requirements', 'create'), 'throttle:30,1']);
            Route::post('{id}', 'update')->whereNumber('id')->middleware([$perm('/requirements', 'edit'), 'throttle:30,1']);
            Route::delete('{id}', 'destroy')->whereNumber('id')->middleware($perm('/requirements', 'delete'));
            Route::post('{id}/status', 'status')->whereNumber('id')->middleware($perm('/requirements', 'edit'));
            Route::post('{id}/invite', 'invite')->whereNumber('id')->middleware([$perm('/requirements', 'edit'), 'throttle:30,1']);
            Route::post('{id}/matches/{matchId}/booking', 'book')->whereNumber(['id', 'matchId'])->middleware($perm('/requirements', 'edit'));
            Route::patch('{id}/matches/{matchId}/booking', 'updateBooking')->whereNumber(['id', 'matchId'])->middleware($perm('/requirements', 'edit'));
            Route::post('{id}/matches/{matchId}/feedback', 'feedback')->whereNumber(['id', 'matchId'])->middleware($perm('/requirements', 'edit'));
            Route::post('{id}/media', 'uploadMedia')->whereNumber('id')->middleware([$perm('/requirements', 'edit'), 'throttle:30,1']);
            Route::delete('{id}/media/{mediaId}', 'deleteMedia')->whereNumber(['id', 'mediaId'])->middleware($perm('/requirements', 'edit'));
        });
    });

    // ---- Console: Admin, Ministry, Department, ZCC --------------------------------
    Route::prefix('console')->group(function () use ($perm) {
        Route::get('dashboard', Console\DashboardController::class)->middleware($perm('/dashboard'));
        Route::get('reports', Console\ReportController::class)->middleware($perm('/reports'));

        Route::prefix('artists')->controller(Console\ArtistController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/artist'));
            Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('/artist'));
            Route::get('{id}/history', 'history')->whereNumber('id')->middleware($perm('/artist'));
            Route::post('{id}/zcc-transfer', 'requestTransfer')->whereNumber('id')->middleware([$perm('/zcc-transfers', 'create'), 'throttle:20,1']);
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm('/artist', 'edit'));
            Route::post('{id}/performance', 'callPerformance')->whereNumber('id')->middleware($perm('/artist', 'edit'));
            Route::patch('{id}/performance/{callId}', 'closePerformance')->whereNumber(['id', 'callId'])->middleware($perm('/artist', 'edit'));
        });

        Route::prefix('zcc-transfers')->controller(Console\ZccTransferController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/zcc-transfers'));
            Route::post('{id}/accept', 'accept')->whereNumber('id')->middleware($perm('/zcc-transfers', 'edit'));
            Route::post('{id}/reject', 'reject')->whereNumber('id')->middleware($perm('/zcc-transfers', 'edit'));
            Route::post('{id}/cancel', 'cancel')->whereNumber('id')->middleware($perm('/zcc-transfers', 'create'));
        });

        Route::prefix('profile-updates')->controller(Console\ProfileUpdateController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/profile-updates'));
            Route::get('report', 'report')->middleware($perm('/profile-updates'));
            Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('/profile-updates'));
            Route::post('{id}/decision', 'decide')->whereNumber('id')->middleware($perm('/profile-updates', 'edit'));
        });

        // DPDP Data Requests (same API as the web console).
        Route::prefix('data-requests')->group(function () use ($perm) {
            $c = \App\Http\Controllers\Api\V1\Console\DataRequestController::class;
            Route::get('/', [$c, 'index'])->middleware($perm('/data-requests'));
            Route::get('{id}', [$c, 'show'])->whereNumber('id')->middleware($perm('/data-requests'));
            Route::post('{id}', [$c, 'update'])->whereNumber('id')->middleware($perm('/data-requests', 'edit'));
        });

        // Account Suspend / Revoke (same API as the web console; authorised in AccountStatusService).
        Route::get('account-status/{id}', [\App\Http\Controllers\Api\V1\Console\AccountStatusController::class, 'show'])->whereNumber('id');
        Route::post('account-status/{id}', [\App\Http\Controllers\Api\V1\Console\AccountStatusController::class, 'update'])->whereNumber('id');

        Route::controller(Console\BookingController::class)->group(function () use ($perm) {
            Route::get('bookings', 'index')->middleware($perm('/bookings'));
            Route::get('bookings/confirmed', 'confirmed')->middleware($perm('/bookings'));
            Route::get('bookings/{id}', 'show')->whereNumber('id')->middleware($perm('/bookings'));
            Route::post('bookings/{id}/status', 'status')->whereNumber('id')->middleware($perm('/bookings', 'edit'));
            Route::get('partners', 'partners')->middleware($perm('/engagement-partners'));
            Route::get('partners/{id}', 'partner')->whereNumber('id')->middleware($perm('/engagement-partners'));
            Route::patch('partners/{id}/status', 'partnerStatus')->whereNumber('id')->middleware($perm('/engagement-partners', 'edit'));
            Route::patch('partners/{id}/verify', 'partnerVerify')->whereNumber('id')->middleware($perm('/engagement-partners', 'edit'));
        });

        Route::prefix('events')->controller(Console\EventController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/event'));
            Route::get('options', 'options')->middleware($perm('/event', 'create|edit'));
            Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('/event'));
            Route::post('/', 'store')->middleware($perm('/event', 'create'));
            Route::post('{id}', 'update')->whereNumber('id')->middleware($perm('/event', 'edit'));
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm('/event', 'edit'));
            Route::delete('{id}', 'destroy')->whereNumber('id')->middleware($perm('/event', 'delete'));
            Route::post('{id}/media', 'uploadMedia')->whereNumber('id')->middleware([$perm('/event', 'edit'), 'throttle:30,1']);
            Route::delete('media/{mediaId}', 'deleteMedia')->whereNumber('mediaId')->middleware($perm('/event', 'delete'));
        });

        // Announcements, Performance Centres, Workshops (shared services with the web console).
        foreach ([
            ['announcements', Console\AnnouncementController::class, '/announcements', false],
            ['art-centres', Console\ArtCentreController::class, '/art-centres', true],
            ['workshops', Console\WorkshopController::class, '/workshops', true],
        ] as [$prefix, $controller, $module, $hasOptions]) {
            Route::prefix($prefix)->controller($controller)->group(function () use ($perm, $module, $hasOptions) {
                Route::get('/', 'index')->middleware($perm($module));
                if ($hasOptions) {
                    Route::get('options', 'options')->middleware($perm($module));
                    Route::get('districts', 'districts')->middleware($perm($module));
                }
                Route::get('{id}', 'show')->whereNumber('id')->middleware($perm($module));
                Route::post('/', 'store')->middleware([$perm($module, 'create'), 'throttle:30,1']);
                Route::post('{id}', 'update')->whereNumber('id')->middleware([$perm($module, 'edit'), 'throttle:30,1']);
                Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm($module, 'edit'));
                Route::delete('{id}', 'destroy')->whereNumber('id')->middleware($perm($module, 'delete'));
            });
        }
        Route::prefix('zcc-master')->controller(Console\ZccMasterController::class)->group(function () use ($perm) {
            Route::get('/', 'index')->middleware($perm('/zcc-master'));
            Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('/zcc-master'));
            Route::post('{id}', 'update')->whereNumber('id')->middleware([$perm('/zcc-master', 'edit'), 'throttle:30,1']);
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm('/zcc-master', 'edit'));
        });

        // Masters: each resource is its own module (page_url /{resource}).
        Route::get('masters', [Console\MasterController::class, 'resources']);
        foreach (array_keys(Console\MasterController::RESOURCES) as $resource) {
            Route::prefix("masters/{$resource}")->controller(Console\MasterController::class)->group(function () use ($perm, $resource) {
                Route::get('/', 'index')->middleware($perm("/{$resource}"))->defaults('resource', $resource);
                Route::post('/', 'store')->middleware($perm("/{$resource}", 'create'))->defaults('resource', $resource);
                Route::post('{id}', 'update')->whereNumber('id')->middleware($perm("/{$resource}", 'edit'))->defaults('resource', $resource);
                Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm("/{$resource}", 'edit'))->defaults('resource', $resource);
            });
        }

        Route::controller(Console\AccessController::class)->group(function () use ($perm) {
            Route::get('permissions', 'permissions')->middleware($perm('/permissions'));
            Route::patch('permissions', 'updatePermission')->middleware([$perm('/permissions', 'edit'), 'throttle:120,1']);
            Route::post('roles', 'storeRole')->middleware($perm('/role', 'create'));
            Route::post('roles/{id}', 'updateRole')->whereNumber('id')->middleware($perm('/role', 'edit'));
            Route::patch('roles/{id}/status', 'roleStatus')->whereNumber('id')->middleware($perm('/role', 'edit'));
            Route::patch('roles/{id}/two-factor', 'roleTwoFactor')->whereNumber('id')->middleware($perm('/role', 'edit'));
            Route::get('users/options', 'userOptions')->middleware($perm('/users', 'create|edit'));
            Route::get('users/{id}', 'showUser')->whereNumber('id')->middleware($perm('/users'));
            Route::post('users', 'storeUser')->middleware([$perm('/users', 'create'), 'throttle:20,1']);
            Route::post('users/{id}', 'updateUser')->whereNumber('id')->middleware([$perm('/users', 'edit'), 'throttle:30,1']);
        });

        Route::controller(Console\AdminController::class)->group(function () use ($perm) {
            Route::get('users', 'users')->middleware($perm('/users'));
            Route::patch('users/{id}/status', 'userStatus')->whereNumber('id')->middleware($perm('/users', 'edit'));
            Route::get('roles', 'roles')->middleware($perm('/role'));
            Route::get('newsletter', 'newsletter')->middleware($perm('/newsletter'));
            Route::controller(Console\NewsletterEventController::class)->group(function () use ($perm) {
                Route::get('newsletter/events', 'events')->middleware($perm('/newsletter'));
                Route::get('newsletter/events/{id}/history', 'history')->whereNumber('id')->middleware($perm('/newsletter'));
                Route::post('newsletter/events/{id}/send', 'send')->whereNumber('id')->middleware([$perm('/newsletter', 'edit'), 'throttle:20,1']);
            });
            Route::get('logs', 'logs')->middleware($perm('/logs'));
            Route::get('activity-logs', [\App\Http\Controllers\Api\V1\Console\ActivityLogController::class, 'index'])->middleware($perm('/activity-logs'));
            // Each content type checks its own module inside the controller.
            Route::get('cms', 'cmsResources');
            Route::controller(Console\CmsEditController::class)->group(function () {
                Route::get('cms/{resource}/options', 'options')->where('resource', '[a-z-]+');
                Route::get('cms/{resource}/{id}', 'show')->where('resource', '[a-z-]+')->whereNumber('id');
                Route::post('cms/{resource}', 'store')->where('resource', '[a-z-]+')->middleware('throttle:30,1');
                Route::post('cms/{resource}/{id}', 'update')->where('resource', '[a-z-]+')->whereNumber('id')->middleware('throttle:30,1');
                Route::delete('cms/{resource}/{id}', 'destroy')->where('resource', '[a-z-]+')->whereNumber('id');
            });
            Route::get('cms/{resource}', 'cms')->where('resource', '[a-z-]+');
            Route::patch('cms/{resource}/{id}/status', 'cmsStatus')->where('resource', '[a-z-]+')->whereNumber('id');
        });
    });
});
