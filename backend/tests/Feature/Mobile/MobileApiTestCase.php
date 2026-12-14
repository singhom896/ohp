<?php

namespace Tests\Feature\Mobile;

use App\Models\User;
use App\Providers\MobileApiServiceProvider;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

/**
 * Base class for the mobile API tests.
 *
 * The OHP schema is PostgreSQL-specific, so these tests need a PostgreSQL
 * copy of the database with the roles / modules / permissions seeded.
 * They are skipped unless MOBILE_API_TEST_DB names that database, e.g.
 *
 *   MOBILE_API_TEST_DB=ohp_db_test php artisan test tests/Feature/Mobile
 *
 * Every test runs in a transaction that is rolled back.
 */
abstract class MobileApiTestCase extends TestCase
{
    use DatabaseTransactions;

    protected function setUp(): void
    {
        $db = getenv('MOBILE_API_TEST_DB') ?: ($_ENV['MOBILE_API_TEST_DB'] ?? null);
        if (! $db) {
            $this->markTestSkipped('Set MOBILE_API_TEST_DB to a PostgreSQL copy of the OHP database to run the mobile API tests.');
        }
        if ($db === 'ohp_db') {
            $this->markTestSkipped('Refusing to run against the main database (ohp_db). Use a copy.');
        }

        $this->testDb = $db;
        parent::setUp();
        $this->beforeApplicationDestroyed(fn () => app('db')->purge('pgsql'));

        // APP_URL may contain a sub-folder (http://localhost/ohp/backend/). The test client
        // builds request URLs with url(), which would put that folder in front of every
        // path, so no route would match. Test requests are made from the host root.
        \Illuminate\Support\Facades\URL::forceRootUrl('http://localhost');

        // Load /api/mobile/v1 whether or not the provider is registered in bootstrap/providers.php.
        if (! app('router')->getRoutes()->getByName('mobile.')) {
            MobileApiServiceProvider::registerRoutes();
            app('router')->getRoutes()->refreshNameLookups();
        }
    }

    private string $testDb = '';

    /**
     * Points the pgsql connection at the test database before DatabaseTransactions
     * opens its transaction, so every write is rolled back and ohp_db is never used.
     */
    protected function refreshApplication(): void
    {
        parent::refreshApplication();
        // A cached config (bootstrap/cache/config.php) ignores phpunit.xml's <env> values,
        // so the test-only drivers are set here: nothing reaches the app's real cache
        // (rate limits, OTPs), mailbox, queue or sessions.
        $this->app['config']->set([
            'database.default' => 'pgsql',
            'database.connections.pgsql.database' => $this->testDb,
            'cache.default' => 'array',
            'mail.default' => 'array',
            'queue.default' => 'sync',
            'session.driver' => 'array',
        ]);
        $this->app->forgetInstance('cache');
        $this->app->forgetInstance('cache.store');
        $this->app->forgetInstance('mail.manager');
        $this->app->forgetInstance('mailer');
        $this->app['db']->purge('pgsql');
    }

    protected function connectionsToTransact(): array
    {
        return ['pgsql'];
    }

    protected function userOfRole(int $role, array $where = []): User
    {
        $user = User::query()->where('role_id', $role)->where('active', 1)->where($where)->orderBy('id')->first();
        if (! $user) {
            $this->markTestSkipped("No active user with role {$role} in the test database.");
        }

        return $user;
    }

    /** Authorization header for a user (JWT from the same api guard the app uses). */
    protected function bearer(User $user): array
    {
        return ['Authorization' => 'Bearer '.auth('api')->login($user), 'Accept' => 'application/json'];
    }

    protected function mobile(string $method, string $uri, ?User $user = null, array $data = [])
    {
        $headers = $user ? $this->bearer($user) : ['Accept' => 'application/json'];
        app('auth')->forgetGuards();

        return $this->json($method, '/api/mobile/v1/'.ltrim($uri, '/'), $data, $headers);
    }
}
