<?php

use App\Http\Controllers\Api\V1\AccountDeletionController;
use App\Http\Controllers\Api\V1\Artist\ArtistApplicationController;
use App\Http\Controllers\Api\V1\Artist\ArtistProfileController;
use App\Http\Controllers\Api\V1\Artist\CalendarController;
use App\Http\Controllers\Api\V1\Artist\GroupMemberController;
use App\Http\Controllers\Api\V1\Artist\MyGroupsController;
use App\Http\Controllers\Api\V1\Artist\OpportunityController;
use App\Http\Controllers\Api\V1\Artist\RegistrationCardController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CaptchaController;
use App\Http\Controllers\Api\V1\Console\AnnouncementController;
use App\Http\Controllers\Api\V1\Console\ArtCentreController;
use App\Http\Controllers\Api\V1\Console\ArtistImportController;
use App\Http\Controllers\Api\V1\Console\ArtistPerformanceController;
use App\Http\Controllers\Api\V1\Console\ArtistRegistrationController;
use App\Http\Controllers\Api\V1\Console\BannerController;
use App\Http\Controllers\Api\V1\Console\BookingController;
use App\Http\Controllers\Api\V1\Console\ConsoleController;
use App\Http\Controllers\Api\V1\Console\ContentController;
use App\Http\Controllers\Api\V1\Console\CountryController;
use App\Http\Controllers\Api\V1\Console\DataRequestController;
use App\Http\Controllers\Api\V1\Console\DocumentController;
use App\Http\Controllers\Api\V1\Console\EngagementPartnerController;
use App\Http\Controllers\Api\V1\Console\EventController;
use App\Http\Controllers\Api\V1\Console\GalleryController;
use App\Http\Controllers\Api\V1\Console\LogController;
use App\Http\Controllers\Api\V1\Console\LookupController;
use App\Http\Controllers\Api\V1\Console\MasterDataController;
use App\Http\Controllers\Api\V1\Console\MenuController;
use App\Http\Controllers\Api\V1\Console\MessageTemplateController;
use App\Http\Controllers\Api\V1\Console\MinisterController;
use App\Http\Controllers\Api\V1\Console\ModuleController;
use App\Http\Controllers\Api\V1\Console\NewsletterController as ConsoleNewsletterController;
use App\Http\Controllers\Api\V1\Console\PermissionController;
use App\Http\Controllers\Api\V1\Console\ProfileUpdateController;
use App\Http\Controllers\Api\V1\Console\ReportController;
use App\Http\Controllers\Api\V1\Console\RoleController;
use App\Http\Controllers\Api\V1\Console\TestimonialController;
use App\Http\Controllers\Api\V1\Console\UserController;
use App\Http\Controllers\Api\V1\Console\VideoController;
use App\Http\Controllers\Api\V1\Console\WorkshopController;
use App\Http\Controllers\Api\V1\Console\ZccController;
use App\Http\Controllers\Api\V1\Console\ZccTransferController;
use App\Http\Controllers\Api\V1\NewsletterController;
use App\Http\Controllers\Api\V1\KycFileController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PrivacyController;
use App\Http\Controllers\Api\V1\Partner\ArtistSearchController;
use App\Http\Controllers\Api\V1\Partner\EngagementController;
use App\Http\Controllers\Api\V1\Partner\ProfileController;
use App\Http\Controllers\Api\V1\Partner\RequirementController;
use App\Http\Controllers\Api\V1\PasswordResetController;
use App\Http\Controllers\Api\V1\PasswordSetupController;
use App\Http\Controllers\Api\V1\PublicContentController;
use App\Http\Controllers\Api\V1\PublicPagesController;
use App\Http\Controllers\Api\V1\RegistrationController;
use App\Http\Controllers\Api\V1\VisitorController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Opportunity Hub REST API  -  base URL: {APP_URL}/api/v1
|--------------------------------------------------------------------------
| Consumed by the Next.js frontend (frontend/). Every response uses the
| envelope in App\Http\Controllers\Api\Concerns\ApiResponse.
|
| Console (after-login) routes use the same access rules as the Blade panel
| under /cp: `jwt` authenticates, `api.permission:<module page_url>,<action>`
| checks the modules + permissions tables (App\Http\Middleware\ApiPermission).
|
| IDs are plain integers; access is enforced server-side on every call.
| File uploads: send multipart/form-data. PHP does not parse multipart PUT
| bodies, so every update also accepts POST /{id}.
*/

Route::prefix('v1')->group(function () {

    // DPDP: private KYC documents, opened only from a signed, short-lived link
    // (App\Support\KycStorage::url). The link itself is the credential.
    Route::get('kyc/file', [KycFileController::class, 'show'])->name('kyc.file')->middleware(['signed:relative', 'throttle:60,1']);

    // Image + single-use key for the login / register forms.
    Route::get('captcha', [CaptchaController::class, 'show'])->middleware('throttle:30,1');

    // Public website content (no login): CMS pages and footer links.
    Route::prefix('public')->middleware('throttle:240,1')->controller(PublicContentController::class)->group(function () {
        Route::get('pages/{slug}', 'page')->where('slug', '[a-z0-9-]+');
        Route::get('footer-links', 'footerLinks');
        Route::get('main-menu', 'mainMenu');
        Route::get('gallery', 'gallery');
        Route::get('banners', 'banners');
    });

    // Public website pages linked from the header menu (no login).
    Route::prefix('public')->middleware('throttle:240,1')->controller(PublicPagesController::class)->group(function () {
        Route::get('art-forms', 'artForms');
        Route::get('documents', 'documents');
        Route::get('media', 'media');
        Route::get('events', 'events');
        Route::get('events/{id}', 'event')->whereNumber('id');
        Route::get('events/posted/{id}', 'postedEvent')->whereNumber('id');
        Route::get('home', 'home');
        Route::get('artists', 'artists');
        Route::get('artists/{id}', 'artist')->whereNumber('id');
        Route::get('opportunities', 'opportunities');
        Route::get('opportunities/{id}', 'opportunity')->whereNumber('id');
    });

    // Announcements of the Ministry and the ZCCs (home page).
    Route::get('public/announcements', [AnnouncementController::class, 'published'])->middleware('throttle:240,1');
    Route::get('public/announcements/{id}', [AnnouncementController::class, 'publishedOne'])->whereNumber('id')->middleware('throttle:240,1');

    // Workshops added by the Ministry / ZCCs (website /workshop page).
    Route::get('public/workshops', [WorkshopController::class, 'published'])->middleware('throttle:240,1');

    // Newsletter (footer sign-up, confirmation and unsubscribe pages; no login).
    Route::prefix('public/newsletter')->controller(NewsletterController::class)->group(function () {
        Route::post('subscribe', 'subscribe')->middleware('throttle:10,1');
        Route::post('verify', 'verify')->middleware('throttle:30,1');
        Route::get('unsubscribe', 'unsubscribeInfo')->middleware('throttle:30,1');
        Route::post('unsubscribe', 'unsubscribe')->middleware('throttle:30,1');
    });

    // DPDP right to erasure without signing in (Next.js /delete-account, linked from the Site Map).
    Route::prefix('public/delete-account')->controller(AccountDeletionController::class)->group(function () {
        Route::post('otp', 'sendOtp')->middleware('throttle:6,1');
        Route::post('/', 'submit')->middleware('throttle:10,1');
    });

    // Website visitor counter (footer; no login).
    Route::prefix('public/visitors')->controller(VisitorController::class)->group(function () {
        Route::get('/', 'show')->middleware('throttle:240,1');
        Route::post('hit', 'hit')->middleware('throttle:10,1');
    });

    // Public registration helpers (form options, email OTP). Outside /auth so the
    // Next.js generic /api proxy can forward them.
    Route::prefix('registration')->controller(RegistrationController::class)->group(function () {
        Route::get('options', 'options');
        Route::post('otp/{channel}/send', 'sendOtp')->whereIn('channel', ['email', 'mobile'])->middleware('throttle:6,1');
        Route::post('otp/{channel}/verify', 'verifyOtp')->whereIn('channel', ['email', 'mobile'])->middleware('throttle:20,1');
    });

    Route::prefix('auth')->group(function () {
        Route::middleware('throttle:10,1')->group(function () {
            Route::post('login', [AuthController::class, 'login']);
            // Two-step login (2FA): OTP step after a correct password
            Route::post('login/two-factor', [AuthController::class, 'twoFactorVerify']);
            Route::post('register', [AuthController::class, 'register']);
            // Forgot / reset password (Next.js /forgot-password, /reset-password)
            Route::post('forgot-password', [PasswordResetController::class, 'forgot']);
            Route::post('reset-password', [PasswordResetController::class, 'reset']);
        });
        Route::post('reset-password/check', [PasswordResetController::class, 'check'])->middleware('throttle:30,1');
        Route::post('login/two-factor/resend', [AuthController::class, 'twoFactorResend'])->middleware('throttle:6,1');

        // First password for admin-created / imported accounts (Next.js /set-password)
        Route::post('password-setup/check', [PasswordSetupController::class, 'check'])->middleware('throttle:30,1');
        Route::post('password-setup', [PasswordSetupController::class, 'store'])->middleware('throttle:10,1');

        // Accepts an expired token (inside the refresh window), so no `jwt` middleware.
        Route::post('refresh', [AuthController::class, 'refresh'])->middleware('throttle:30,1');

        Route::middleware('jwt')->group(function () {
            Route::get('me', [AuthController::class, 'me']);
            Route::post('logout', [AuthController::class, 'logout']);
            Route::post('switch-account', [AuthController::class, 'switchAccount'])->middleware('throttle:20,1');
        });
    });

    Route::middleware(['jwt', 'throttle:240,1'])->group(function () {

        // ---- Signed-in user's own console --------------------------------
        Route::prefix('console')->controller(ConsoleController::class)->group(function () {
            Route::get('menu', 'menu');
            Route::get('dashboard', 'dashboard')->middleware('api.permission:/dashboard,view');
            Route::get('profile', 'profile');
            Route::put('profile', 'updateProfile');
            Route::put('password', 'updatePassword')->middleware('throttle:10,1');
        });
        // ---- Artist "My Profile" (roles 5, 6, 7; checked in the controller) ----
        Route::prefix('artist/profile')->controller(ArtistProfileController::class)->group(function () {
            Route::get('/', 'show');
            Route::post('/', 'update')->middleware('throttle:30,1');
        });

        // ---- Artist "My Application": status, details, preview, history (roles 5, 6, 7) ----
        Route::prefix('artist/application')->controller(ArtistApplicationController::class)->group(function () {
            Route::get('/', 'index');
            Route::get('details', 'details');
            Route::get('preview', 'preview');
            Route::get('history', 'history');
        });

        // ---- Artist Management -> Update Requests (ZCC Nodal Officers, Admins) ----
        Route::prefix('profile-updates')->controller(ProfileUpdateController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/profile-updates,view');
            Route::get('report', 'report')->middleware('api.permission:/profile-updates,view');
            Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/profile-updates,view');
            Route::post('{id}/decision', 'decide')->whereNumber('id')->middleware(['api.permission:/profile-updates,edit', 'throttle:30,1']);
        });

        // ---- DPDP: Data Requests (correction / erasure), handled by Admins and ZCC Nodal Officers ----
        Route::prefix('data-requests')->group(function () {
            Route::get('/', [DataRequestController::class, 'index'])->middleware('api.permission:/data-requests,view');
            Route::get('{id}', [DataRequestController::class, 'show'])->whereNumber('id')->middleware('api.permission:/data-requests,view');
            Route::patch('{id}', [DataRequestController::class, 'update'])->whereNumber('id')->middleware('api.permission:/data-requests,edit');
            Route::post('{id}', [DataRequestController::class, 'update'])->whereNumber('id')->middleware('api.permission:/data-requests,edit');
        });

        // Account Suspend / Revoke (Super Admin; ZCC for its own artists). Authorised in AccountStatusService.
        Route::get('account-status/{id}', [\App\Http\Controllers\Api\V1\Console\AccountStatusController::class, 'show'])->whereNumber('id');
        Route::post('account-status/{id}', [\App\Http\Controllers\Api\V1\Console\AccountStatusController::class, 'update'])->whereNumber('id');

        // ---- DPDP: Privacy & Data Settings (every signed-in user; a statutory right, so no module permission) ----
        Route::prefix('privacy')->group(function () {
            Route::get('/', [PrivacyController::class, 'show']);
            Route::post('directory', [PrivacyController::class, 'directory']);
            Route::post('requests', [PrivacyController::class, 'storeRequest']);
            Route::post('requests/{id}/withdraw', [PrivacyController::class, 'withdraw'])->whereNumber('id');
        });

        // ---- Own in-app notifications (every signed-in user) ----
        Route::prefix('notifications')->controller(NotificationController::class)->group(function () {
            Route::get('/', 'index');
            Route::get('count', 'count');
            Route::patch('{id}/read', 'read')->whereNumber('id');
            Route::post('read-all', 'readAll');
        });

        // ---- Engagement Partner console (role 11; checked in the controllers) ----
        Route::prefix('partner')->group(function () {
            Route::get('dashboard', [EngagementController::class, 'dashboard'])->middleware('api.permission:/dashboard,view');

            // Update Profile (organisation + account): open to every partner account,
            // like /console/profile; the controller allows role 11 only.
            Route::controller(ProfileController::class)->prefix('profile')->group(function () {
                Route::get('/', 'show');
                Route::post('/', 'update')->middleware('throttle:30,1');
            });

            // Opportunities: post, manage, engagement requests, bookings, feedback, event media.
            Route::controller(RequirementController::class)->prefix('requirements')->group(function () {
                Route::get('/', 'index')->middleware('api.permission:/requirements,view');
                Route::get('options', 'options')->middleware('api.permission:/requirements,view');
                Route::get('match-count', 'matchCount')->middleware(['api.permission:/requirements,view', 'throttle:60,1']);
                // OTP for the contact email / mobile (required to publish).
                Route::post('otp/{channel}/send', 'sendOtp')->whereIn('channel', ['email', 'mobile'])->middleware(['api.permission:/requirements,create', 'throttle:6,1']);
                Route::post('otp/{channel}/verify', 'verifyOtp')->whereIn('channel', ['email', 'mobile'])->middleware(['api.permission:/requirements,create', 'throttle:20,1']);
                Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/requirements,view');
                Route::post('/', 'store')->middleware(['api.permission:/requirements,create', 'throttle:20,1']);
                Route::put('{id}', 'update')->whereNumber('id')->middleware(['api.permission:/requirements,edit', 'throttle:30,1']);
                Route::post('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/requirements,edit');
                Route::delete('{id}', 'destroy')->whereNumber('id')->middleware('api.permission:/requirements,delete');
                Route::post('{id}/invite', 'invite')->whereNumber('id')->middleware(['api.permission:/requirements,edit', 'throttle:30,1']);
                Route::post('{id}/matches/{matchId}/booking', 'book')->whereNumber(['id', 'matchId'])->middleware(['api.permission:/requirements,edit', 'throttle:30,1']);
                Route::patch('{id}/matches/{matchId}/booking', 'updateBooking')->whereNumber(['id', 'matchId'])->middleware(['api.permission:/requirements,edit', 'throttle:30,1']);
                Route::post('{id}/matches/{matchId}/feedback', 'feedback')->whereNumber(['id', 'matchId'])->middleware(['api.permission:/requirements,edit', 'throttle:30,1']);
                Route::post('{id}/media', 'uploadMedia')->whereNumber('id')->middleware(['api.permission:/requirements,edit', 'throttle:60,1']);
                Route::delete('{id}/media/{mediaId}', 'deleteMedia')->whereNumber(['id', 'mediaId'])->middleware('api.permission:/requirements,edit');
            });

            // Artist search is also used when posting an opportunity (artist picker), so it checks the /requirements module.
            Route::controller(ArtistSearchController::class)->group(function () {
                Route::get('artists', 'index')->middleware('api.permission:/requirements,view');
                Route::get('artists/{id}', 'show')->whereNumber('id')->middleware('api.permission:/requirements,view');
                Route::get('artists/{id}/calendar', 'calendar')->whereNumber('id')->middleware('api.permission:/requirements,view');
                Route::get('shortlist', 'shortlist')->middleware('api.permission:/shortlist,view');
                Route::post('shortlist', 'addToShortlist')->middleware(['api.permission:/requirements,edit', 'throttle:60,1']);
                Route::delete('shortlist/{artistId}', 'removeFromShortlist')->whereNumber('artistId')->middleware('api.permission:/requirements,edit');
            });

            Route::controller(EngagementController::class)->group(function () {
                Route::get('engagements', 'engagements')->middleware('api.permission:/engagements,view');
                Route::get('bookings', 'bookings')->middleware('api.permission:/partner-bookings,view');
                // Engagement Reports are part of the partner dashboard (no separate Reports module).
                Route::get('reports', 'reports')->middleware('api.permission:/dashboard,view');
            });
        });

        // ---- Artist / Group accounts (roles 5, 6, 7; checked in the controllers) ----
        // Opportunities, booking requests, confirmed performances, saved, history.
        Route::prefix('artist/opportunities')->controller(OpportunityController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/opportunities,view');
            Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/opportunities,view');
            Route::post('{id}/interest', 'interest')->whereNumber('id')->middleware(['api.permission:/opportunities,edit', 'throttle:30,1']);
            Route::post('{id}/save', 'save')->whereNumber('id')->middleware(['api.permission:/opportunities,edit', 'throttle:60,1']);
            Route::post('{id}/feedback', 'feedback')->whereNumber('id')->middleware(['api.permission:/opportunities,edit', 'throttle:30,1']);
        });
        Route::get('artist/art-centres', [ArtCentreController::class, 'forArtist'])->middleware('api.permission:/performance-centres,view');
        Route::get('artist/workshops', [WorkshopController::class, 'forArtist'])->middleware('api.permission:/upcoming-workshops,view');
        Route::get('artist/registration-card', [RegistrationCardController::class, 'show'])->middleware('api.permission:/registration-card,view');
        Route::prefix('artist/calendar')->controller(CalendarController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/calendar,view');
            Route::put('/', 'update')->middleware(['api.permission:/calendar,edit', 'throttle:60,1']);
        });
        Route::prefix('artist/group-members')->controller(GroupMemberController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/group-members,view');
            Route::get('lookup', 'lookup')->middleware(['api.permission:/group-members,create', 'throttle:30,1']);
            Route::get('search', 'search')->middleware(['api.permission:/group-members,create', 'throttle:60,1']);
            Route::post('/', 'store')->middleware(['api.permission:/group-members,create', 'throttle:30,1']);
            Route::delete('{artistId}', 'destroy')->whereNumber('artistId')->middleware('api.permission:/group-members,delete');
        });
        Route::prefix('artist/my-groups')->controller(MyGroupsController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/my-groups,view');
            Route::post('/', 'store')->middleware(['api.permission:/my-groups,create', 'throttle:10,1']);
        });

        // ---- Administration: Engagement Partners, Reports & MIS ----
        Route::prefix('engagement-partners')->controller(EngagementPartnerController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/engagement-partners,view');
            Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/engagement-partners,view');
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/engagement-partners,edit');
            Route::patch('{id}/verify', 'verify')->whereNumber('id')->middleware('api.permission:/engagement-partners,edit');
        });
        Route::get('reports/overview', [ReportController::class, 'overview'])->middleware('api.permission:/reports,view');
        // Admins (full) and ZCC Nodal Officers (view): everything.
        Route::prefix('bookings')->controller(BookingController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/bookings,view');
            Route::get('confirmed', 'confirmed')->middleware('api.permission:/bookings,view');
            Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/bookings,view');
            Route::post('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/bookings,edit');
        });

        // ---- CMS Management -> Newsletter ----
        Route::prefix('newsletter')->controller(ConsoleNewsletterController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/newsletter,view');
            Route::get('export', 'export')->middleware('api.permission:/newsletter,view');
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/newsletter,edit');
            Route::delete('{id}', 'destroy')->whereNumber('id')->middleware('api.permission:/newsletter,delete');
            Route::get('events', 'events')->middleware('api.permission:/newsletter,view');
            Route::get('events/{id}/history', 'eventHistory')->whereNumber('id')->middleware('api.permission:/newsletter,view');
            Route::post('events/{id}/send', 'sendEvent')->whereNumber('id')->middleware(['api.permission:/newsletter,edit', 'throttle:20,1']);
        });

        // ---- Dropdown data ------------------------------------------------
        Route::prefix('lookups')->controller(LookupController::class)->group(function () {
            Route::get('options', 'options');
            Route::get('countries', 'countries');
            Route::get('countries/{country}/regions', 'regions')->whereNumber('country');
            Route::get('countries/{country}/art-form-parents', 'artFormParents')->whereNumber('country');
        });

        // ---- Data Management: country-scoped masters ----------------------
        // The slug is passed as a route default ('resource'). Laravel hands route
        // parameters to controllers positionally and appends defaults AFTER {id},
        // so MasterDataController reads 'resource' and 'id' from the route by name.
        foreach (array_keys(MasterDataController::RESOURCES) as $resource) {
            $perm = fn (string $action) => "api.permission:/{$resource},{$action}";

            Route::prefix("masters/{$resource}")
                ->controller(MasterDataController::class)
                ->group(function () use ($perm, $resource) {
                    Route::get('/', 'index')->middleware($perm('view'))->defaults('resource', $resource);
                    Route::post('/', 'store')->middleware($perm('create'))->defaults('resource', $resource);
                    Route::get('{id}', 'show')->whereNumber('id')->middleware($perm('view'))->defaults('resource', $resource);
                    Route::match(['put', 'post'], '{id}', 'update')->whereNumber('id')->middleware($perm('edit'))->defaults('resource', $resource);
                    Route::patch('{id}/status', 'status')->whereNumber('id')->middleware($perm('edit'))->defaults('resource', $resource);
                });
        }

        Route::prefix('countries')->controller(CountryController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/countries,view');
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/countries,edit');
        });

        // ---- CMS, Events, Administration: standard CRUD resources ---------
        // [url prefix, controller, module page_url, has delete]
        $resources = [
            ['banners',      BannerController::class,      '/banners',     true],
            ['ministers',    MinisterController::class,    '/ministers',   true],
            ['content',      ContentController::class,     '/content',     false],
            ['documents',    DocumentController::class,    '/documents',   true],
            ['gallery',      GalleryController::class,     '/gallery',     true],
            ['videos',       VideoController::class,       '/video',       true],
            ['testimonials', TestimonialController::class, '/testimonial', true],
            ['events',       EventController::class,       '/event',       true],
            ['users',        UserController::class,        '/users',       false],
            ['roles',        RoleController::class,        '/role',        false],
            ['modules',      ModuleController::class,      '/modules',     true],
            ['menus',        MenuController::class,        '/menus',       true],
            ['announcements', AnnouncementController::class, '/announcements', true],
            ['zcc-master',   ZccController::class,         '/zcc-master',  false],
            ['art-centres',  ArtCentreController::class,   '/art-centres', true],
            ['workshops',    WorkshopController::class,    '/workshops',   true],
        ];

        // Extra read endpoints some forms need (must be registered before {id}).
        Route::patch('roles/{id}/two-factor', [RoleController::class, 'twoFactor'])->whereNumber('id')->middleware('api.permission:/role,edit');
        Route::get('content/menus', [ContentController::class, 'menus'])->middleware('api.permission:/content,create|edit');
        Route::get('documents/options', [DocumentController::class, 'options'])->middleware('api.permission:/documents,create|edit');
        Route::get('users/options', [UserController::class, 'options'])->middleware('api.permission:/users,create|edit');
        Route::get('modules/options', [ModuleController::class, 'options'])->middleware('api.permission:/modules,create|edit');
        Route::get('modules/tree', [ModuleController::class, 'tree'])->middleware('api.permission:/modules,edit');
        Route::post('modules/reorder', [ModuleController::class, 'reorder'])->middleware('api.permission:/modules,edit');
        Route::get('art-centres/options', [ArtCentreController::class, 'options'])->middleware('api.permission:/art-centres,view');
        Route::get('art-centres/districts', [ArtCentreController::class, 'districts'])->middleware('api.permission:/art-centres,view');
        Route::get('workshops/options', [WorkshopController::class, 'options'])->middleware('api.permission:/workshops,view');
        Route::get('workshops/districts', [WorkshopController::class, 'districts'])->middleware('api.permission:/workshops,view');
        Route::get('menus/options', [MenuController::class, 'options'])->middleware('api.permission:/menus,create|edit');
        Route::get('menus/tree', [MenuController::class, 'tree'])->middleware('api.permission:/menus,edit');
        Route::post('banners/reorder', [BannerController::class, 'reorder'])->middleware('api.permission:/banners,edit');
        Route::post('menus/reorder', [MenuController::class, 'reorder'])->middleware('api.permission:/menus,edit');

        foreach ($resources as [$prefix, $controller, $module, $hasDelete]) {
            Route::prefix($prefix)->controller($controller)->group(function () use ($module, $hasDelete) {
                Route::get('/', 'index')->middleware("api.permission:{$module},view");
                Route::post('/', 'store')->middleware("api.permission:{$module},create");
                Route::get('{id}', 'show')->whereNumber('id')->middleware("api.permission:{$module},view");
                Route::match(['put', 'post'], '{id}', 'update')->whereNumber('id')->middleware("api.permission:{$module},edit");
                Route::patch('{id}/status', 'status')->whereNumber('id')->middleware("api.permission:{$module},edit");
                if ($hasDelete) {
                    Route::delete('{id}', 'destroy')->whereNumber('id')->middleware("api.permission:{$module},delete");
                }
            });
        }

        // Event media (photos / MP4 / YouTube)
        Route::prefix('events')->controller(EventController::class)->group(function () {
            Route::post('{id}/media', 'uploadMedia')->whereNumber('id')->middleware('api.permission:/event,edit');
            Route::patch('media/{mediaId}/status', 'mediaStatus')->whereNumber('mediaId')->middleware('api.permission:/event,edit');
            Route::delete('media/{mediaId}', 'deleteMedia')->whereNumber('mediaId')->middleware('api.permission:/event,delete');
        });

        // Email & SMS Templates (Super Admin): edit only, no create / delete.
        Route::prefix('message-templates')->controller(MessageTemplateController::class)->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/message-templates,view');
            Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/message-templates,view');
            Route::put('{id}', 'update')->whereNumber('id')->middleware('api.permission:/message-templates,edit');
            Route::patch('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/message-templates,edit');
            Route::post('{id}/reset', 'reset')->whereNumber('id')->middleware('api.permission:/message-templates,edit');
            Route::post('{id}/preview', 'preview')->whereNumber('id')->middleware(['api.permission:/message-templates,view', 'throttle:60,1,message-template-preview']);
            Route::post('{id}/test', 'test')->whereNumber('id')->middleware(['api.permission:/message-templates,edit', 'throttle:10,1,message-template-test']);
        });

        // Role permission matrix
        Route::get('permissions', [PermissionController::class, 'index'])->middleware('api.permission:/permissions,view');
        Route::patch('permissions', [PermissionController::class, 'update'])->middleware('api.permission:/permissions,edit');

        // Audit trail
        Route::get('logs', [LogController::class, 'index'])->middleware('api.permission:/logs,view');
        Route::get('activity-logs', [\App\Http\Controllers\Api\V1\Console\ActivityLogController::class, 'index'])->middleware('api.permission:/activity-logs,view');

        // ---- Artist Management --------------------------------------------
        Route::controller(ZccTransferController::class)->prefix('zcc-transfers')->group(function () {
            Route::get('/', 'index')->middleware('api.permission:/zcc-transfers,view');
            Route::post('{id}/accept', 'accept')->whereNumber('id')->middleware('api.permission:/zcc-transfers,edit');
            Route::post('{id}/reject', 'reject')->whereNumber('id')->middleware('api.permission:/zcc-transfers,edit');
            Route::post('{id}/cancel', 'cancel')->whereNumber('id')->middleware('api.permission:/zcc-transfers,create');
        });

        Route::prefix('artists')->group(function () {
            Route::controller(ArtistImportController::class)->prefix('import')->group(function () {
                Route::get('meta', 'meta')->middleware('api.permission:/artist,create');
                Route::get('template/{format}', 'template')->middleware('api.permission:/artist,create');
                Route::post('/', 'upload')->middleware(['api.permission:/artist,create', 'throttle:20,1']);
                Route::get('{token}', 'showState')->whereUuid('token')->middleware('api.permission:/artist,create');
                Route::post('{token}/process', 'processBatch')->whereUuid('token')->middleware('api.permission:/artist,create');
                Route::get('{token}/report', 'report')->whereUuid('token')->middleware('api.permission:/artist,create');
            });

            // Ask another ZCC to take the artist over (ZCC Transfers).
            Route::post('{id}/zcc-transfer', [ZccTransferController::class, 'store'])->whereNumber('id')->middleware(['api.permission:/zcc-transfers,create', 'throttle:20,1']);

            Route::controller(ArtistPerformanceController::class)->prefix('{id}/performance')->whereNumber('id')->middleware('api.permission:/artist,edit')->group(function () {
                Route::post('/', 'store');
                Route::patch('{callId}', 'update')->whereNumber('callId');
            });

            Route::controller(ArtistRegistrationController::class)->group(function () {
                Route::get('/', 'index')->middleware('api.permission:/artist,view');
                Route::get('form-options', 'formOptions')->middleware('api.permission:/artist,create|edit');
                Route::post('/', 'store')->middleware('api.permission:/artist,create');
                Route::get('{id}', 'show')->whereNumber('id')->middleware('api.permission:/artist,view');
                Route::get('{id}/history', 'history')->whereNumber('id')->middleware('api.permission:/artist,view');
                Route::post('{id}', 'update')->whereNumber('id')->middleware('api.permission:/artist,edit');
                Route::patch('{id}/status', 'status')->whereNumber('id')->middleware('api.permission:/artist,edit');
            });
        });
    });
});
