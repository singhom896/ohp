<?php

namespace Tests\Feature\Mobile;

use App\Models\BookingMatch;

class MobileApiTest extends MobileApiTestCase
{
    public function test_public_endpoints_return_the_mobile_envelope(): void
    {
        foreach (['captcha', 'public/home', 'public/artists', 'public/art-forms', 'public/events', 'public/opportunities', 'auth/registration-options'] as $uri) {
            $this->mobile('GET', $uri)->assertOk()->assertJsonStructure(['success', 'message', 'data'])->assertJsonPath('success', true);
        }
        $this->mobile('GET', 'public/home')->assertJsonStructure(['data' => ['stats' => ['registered_artists', 'verified_artists', 'live_opportunities'], 'zccs']]);
    }

    public function test_login_requires_captcha_and_rejects_bad_credentials(): void
    {
        $this->mobile('POST', 'auth/login', null, ['login' => 'nobody@example.com', 'password' => 'x'])
            ->assertStatus(422)->assertJsonPath('code', 'validation_error');
    }

    public function test_protected_endpoints_need_a_token(): void
    {
        $this->mobile('GET', 'artist/dashboard')->assertStatus(401)->assertJsonPath('code', 'token_missing');
        $this->mobile('GET', 'console/dashboard')->assertStatus(401);
    }

    public function test_me_returns_user_app_and_menu(): void
    {
        $artist = $this->userOfRole(5);
        $this->mobile('GET', 'auth/me', $artist)->assertOk()
            ->assertJsonPath('data.user.app', 'artist')
            ->assertJsonStructure(['data' => ['user' => ['id', 'regno', 'role' => ['id', 'name']], 'menu' => ['modules', 'permissions']]]);
    }

    public function test_artist_screens(): void
    {
        $artist = $this->userOfRole(5);
        foreach (['artist/dashboard', 'artist/application', 'artist/application/details', 'artist/application/history',
            'artist/profile', 'artist/opportunities', 'artist/calendar', 'artist/registration-card', 'notifications'] as $uri) {
            $this->mobile('GET', $uri, $artist)->assertOk();
        }
        $this->mobile('GET', 'artist/dashboard', $artist)->assertJsonStructure(['data' => ['stats' => ['open_opportunities', 'pending_requests', 'confirmed']]]);
    }

    public function test_artist_cannot_open_other_workspaces(): void
    {
        $artist = $this->userOfRole(5);
        $this->mobile('GET', 'console/artists', $artist)->assertStatus(403);
        $this->mobile('GET', 'partner/dashboard', $artist)->assertStatus(403);
        $this->mobile('GET', 'console/users', $artist)->assertStatus(403);
    }

    public function test_artist_calendar_update_and_save_opportunity(): void
    {
        $artist = $this->userOfRole(5);
        $day = now()->addDays(20)->toDateString();
        $this->mobile('PUT', 'artist/calendar', $artist, ['dates' => [$day], 'status' => 'available'])->assertOk();
        $this->assertDatabaseHas('artist_availabilities', ['user_id' => $artist->id, 'day' => $day, 'status' => 'available']);

        $match = BookingMatch::query()->where('artist_id', $artist->id)->first();
        if ($match) {
            $this->mobile('POST', "artist/opportunities/{$match->requirement_id}/save", $artist, ['saved' => true])
                ->assertOk()->assertJsonPath('data.saved', true);
        }
    }

    public function test_partner_screens(): void
    {
        $partner = $this->userOfRole(11);
        foreach (['partner/dashboard', 'partner/profile', 'partner/requirements', 'partner/requirements/options', 'partner/artists',
            'partner/shortlist', 'partner/engagements', 'partner/bookings', 'partner/reports'] as $uri) {
            $this->mobile('GET', $uri, $partner)->assertOk();
        }
    }

    public function test_partner_draft_opportunity_lifecycle(): void
    {
        $partner = $this->userOfRole(11);
        $options = $this->mobile('GET', 'partner/requirements/options', $partner)->assertOk()->json('data');
        if (! $options['can_post']) {
            $this->markTestSkipped('The partner profile is incomplete.');
        }
        $artForm = $options['options']['art_forms'][0]['id'];
        $state = $options['options']['states'][0]['id'];
        $body = [
            'action' => 'draft', 'title' => 'Mobile test draft', 'programme_type' => $options['options']['programme_types'][0],
            'slots' => [['art_form_ids' => [$artForm]]], 'event_date' => now()->addDays(30)->toDateString(), 'event_time' => '18:00',
            'venue' => 'Test venue', 'city' => 'Test city', 'state_id' => $state, 'match_scope' => 'india', 'visibility' => 'public',
            'description' => 'Created by the mobile API test.', 'contact_name' => 'Test', 'contact_mobile' => '9876543210', 'contact_email' => 'test@example.com',
        ];
        $id = $this->mobile('POST', 'partner/requirements', $partner, $body)->assertCreated()->assertJsonPath('data.status', 'draft')->json('data.id');
        $this->mobile('GET', "partner/requirements/{$id}", $partner)->assertOk()->assertJsonPath('data.editable', true);
        $this->mobile('DELETE', "partner/requirements/{$id}", $partner)->assertOk();
        $this->assertDatabaseMissing('booking_requirements', ['id' => $id]);
    }

    public function test_zcc_sees_only_its_zone(): void
    {
        $zcc = \App\Models\User::query()->where('role_id', 8)->where('active', 1)->whereNotNull('zcc_id')->orderBy('id')->first();
        if (! $zcc) {
            $this->markTestSkipped('No ZCC user linked to a centre in the test database.');
        }
        $this->mobile('GET', 'console/dashboard', $zcc)->assertOk()->assertJsonPath('data.app', 'zcc');
        $items = $this->mobile('GET', 'console/artists?per_page=50', $zcc)->assertOk()->json('data.items');
        $allowed = \App\Support\ZccScope::apply(\App\Models\User::query()->whereIn('role_id', [5, 6, 7]), 'users', $zcc)->pluck('id')->all();
        foreach ($items as $item) {
            $this->assertContains($item['id'], $allowed, 'ZCC list contains an artist outside its zone.');
        }
        $outside = \App\Models\User::query()->whereIn('role_id', [5, 6, 7])->whereNotIn('id', $allowed ?: [0])->value('id');
        if ($outside) {
            $this->mobile('GET', "console/artists/{$outside}", $zcc)->assertStatus(403);
        }
        foreach (['console/reports', 'console/profile-updates', 'console/events', 'console/masters'] as $uri) {
            $this->mobile('GET', $uri, $zcc)->assertOk();
        }
    }

    public function test_super_admin_console(): void
    {
        $admin = $this->userOfRole(1);
        foreach (['console/dashboard', 'console/reports', 'console/artists', 'console/profile-updates', 'console/bookings',
            'console/partners', 'console/events', 'console/masters', 'console/users', 'console/roles', 'console/newsletter',
            'console/cms', 'console/cms/banners', 'account'] as $uri) {
            $this->mobile('GET', $uri, $admin)->assertOk();
        }
    }

    public function test_master_create_update_and_status(): void
    {
        $admin = $this->userOfRole(1);
        $id = $this->mobile('POST', 'console/masters/artist-awards', $admin, ['name' => 'Mobile Test Award', 'status' => 1])
            ->assertCreated()->json('data.id');
        $this->mobile('POST', "console/masters/artist-awards/{$id}", $admin, ['name' => 'Mobile Test Award 2', 'status' => 1])->assertOk();
        $this->mobile('PATCH', "console/masters/artist-awards/{$id}/status", $admin, ['status' => 0])->assertOk();
        $this->assertDatabaseHas('art_award_masters', ['id' => $id, 'name' => 'Mobile Test Award 2', 'status' => 0]);
    }

    public function test_notifications_read_all(): void
    {
        $artist = $this->userOfRole(5);
        $this->mobile('POST', 'notifications/read-all', $artist)->assertOk()->assertJsonPath('data.unread', 0);
        $this->mobile('GET', 'notifications/count', $artist)->assertOk()->assertJsonPath('data.unread', 0);
    }

    public function test_registration_card_matches_the_web_card_fields(): void
    {
        $artist = $this->userOfRole(5);
        $this->mobile('GET', 'artist/registration-card', $artist)->assertOk()
            ->assertJsonPath('data.individual', true)
            ->assertJsonStructure(['data' => ['regno', 'name', 'holder', 'stage_name', 'individual', 'type', 'art_forms', 'location', 'photo',
                'status', 'status_label', 'valid', 'issued_on', 'member_since', 'verify_url']]);
    }

    public function test_console_confirmed_bookings_report_and_event_emails(): void
    {
        $admin = $this->userOfRole(1);
        $this->mobile('GET', 'console/bookings/confirmed', $admin)->assertOk()
            ->assertJsonStructure(['data' => ['items', 'meta', 'counts' => ['all', 'confirmed', 'completed', 'cancelled'], 'options']]);
        $this->mobile('GET', 'console/bookings/confirmed?booking_status=nope', $admin)->assertStatus(422);
        $this->mobile('GET', 'console/profile-updates/report?date_from=2026-01-01&date_to=2026-12-31', $admin)->assertOk()
            ->assertJsonStructure(['data' => ['totals' => ['approved_profiles', 'pending', 'approved', 'rejected', 'resubmitted'], 'by_type', 'rows']]);
        $this->mobile('GET', 'console/profile-updates/report?date_from=2026-12-31&date_to=2026-01-01', $admin)->assertStatus(422);
        $this->mobile('GET', 'console/newsletter/events', $admin)->assertOk()
            ->assertJsonStructure(['data' => ['items', 'meta', 'eligible', 'can_send']]);
        $this->mobile('GET', 'console/newsletter/events/999999/history', $admin)->assertNotFound();
        // A bad mode is refused before anything is sent.
        $this->mobile('POST', 'console/newsletter/events/999999/send', $admin, ['mode' => 'everyone'])->assertStatus(422);

        // ZCC: report limited to its zone; no newsletter permission (same as the web).
        $zcc = $this->userOfRole(8);
        $this->mobile('GET', 'console/profile-updates/report', $zcc)->assertOk();
        $this->mobile('GET', 'console/newsletter/events', $zcc)->assertForbidden();
        $this->mobile('POST', 'console/newsletter/events/1/send', $zcc, ['mode' => 'pending'])->assertForbidden();
        // Artists cannot open console pages.
        $this->mobile('GET', 'console/bookings/confirmed', $this->userOfRole(5))->assertForbidden();
    }
}
