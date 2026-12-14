<?php

namespace Tests\Feature\Mobile;

use App\Http\Controllers\Mobile\V1\Auth\MobileCaptcha;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

/**
 * Mobile sign-up, CAPTCHA and password recovery (mobile-owned code, no web controller).
 * Runs on the MOBILE_API_TEST_DB copy inside a rolled-back transaction.
 */
class MobileSignUpTest extends MobileApiTestCase
{
    /** A mobile CAPTCHA key whose answer is known (test only). */
    private function solvedCaptcha(string $answer = 'ABCDE'): array
    {
        $key = MobileCaptcha::issue()['key'];
        $call = fn (string $m, string $v) => (function () use ($m, $v) {
            $r = new \ReflectionMethod(MobileCaptcha::class, $m);

            return $r->invoke(null, $v);
        })();
        Cache::put($call('cacheKey', $key), $call('digest', $answer), 300);

        return ['captcha' => strtolower($answer), 'captcha_key' => $key];
    }

    public function test_captcha_is_a_png_with_a_single_use_key(): void
    {
        $res = $this->mobile('GET', 'captcha')->assertOk()->assertHeader('Cache-Control', 'no-store, private');
        $this->assertStringStartsWith('data:image/png;base64,', $res->json('data.img'));
        $this->assertSame(40, strlen($res->json('data.key')));

        $solved = $this->solvedCaptcha();
        $this->assertTrue(MobileCaptcha::check($solved['captcha'], $solved['captcha_key']));
        $this->assertFalse(MobileCaptcha::check($solved['captcha'], $solved['captcha_key']), 'a key works once');
    }

    public function test_a_web_captcha_key_is_not_accepted_by_the_mobile_api(): void
    {
        $webKey = $this->json('GET', '/api/v1/captcha')->assertOk()->json('data.key');
        $this->mobile('POST', 'auth/login', null, ['login' => 'x@example.org', 'password' => 'x', 'captcha' => 'ABCDE', 'captcha_key' => $webKey])
            ->assertStatus(422)->assertJsonPath('errors.captcha.0', 'The CAPTCHA code is incorrect or has expired. Please try again.');
    }

    public function test_login_with_a_solved_captcha_checks_credentials(): void
    {
        $this->mobile('POST', 'auth/login', null, ['login' => 'nobody@example.org', 'password' => 'Wrong#123'] + $this->solvedCaptcha())
            ->assertStatus(401)->assertJsonPath('code', 'invalid_credentials');
    }

    public function test_registration_options(): void
    {
        $this->mobile('GET', 'auth/registration-options')->assertOk()
            ->assertJsonStructure(['data' => ['organisation_types', 'partner_types', 'states', 'districts', 'email_otp_enabled', 'mobile_otp_enabled', 'otp_minutes', 'resend_seconds']]);
    }

    public function test_otp_send_rejects_a_registered_email_and_verify_rejects_a_wrong_code(): void
    {
        config(['otp.email_enabled' => true]);
        $taken = User::query()->whereNotNull('email')->value('email');
        $this->mobile('POST', 'auth/otp/email/send', null, ['email' => $taken])
            ->assertStatus(422)->assertJsonPath('errors.email.0', 'This email address is already registered.');

        $this->mobile('POST', 'auth/otp/email/verify', null, ['email' => 'new.person@example.org', 'otp' => '000000'])
            ->assertStatus(422);
    }

    public function test_switched_off_otp_channel_is_404(): void
    {
        config(['otp.mobile_enabled' => false]);
        $this->mobile('POST', 'auth/otp/mobile/send', null, ['mobile' => '9876500000'])
            ->assertStatus(404)->assertJsonPath('code', 'otp_disabled');
    }

    public function test_register_validates_and_creates_an_individual_artist(): void
    {
        config(['otp.email_enabled' => false, 'otp.mobile_enabled' => false]);

        $this->mobile('POST', 'auth/register', null, ['account_type' => 'artist'] + $this->solvedCaptcha())
            ->assertStatus(422)->assertJsonValidationErrors(['first_name', 'email', 'mobile', 'password', 'state_id', 'terms']);

        $state = DB::table('states')->join('districts', 'districts.StateCode', '=', 'states.StateCode')
            ->select('states.id as state_id', 'districts.id as district_id')->first();
        $mobile = '9'.str_pad((string) random_int(0, 999999999), 9, '0', STR_PAD_LEFT);

        $res = $this->mobile('POST', 'auth/register', null, [
            'account_type' => 'artist',
            'first_name' => 'Mobile',
            'last_name' => 'Tester',
            'email' => "mobile.tester.{$mobile}@example.org",
            'mobile' => $mobile,
            'password' => 'Secret#123',
            'password_confirmation' => 'Secret#123',
            'terms' => '1',
            'privacy' => '1',
            'state_id' => $state->state_id,
            'district_id' => $state->district_id,
            'city' => 'Pune',
            'pincode' => '411001',
        ] + $this->solvedCaptcha())->assertCreated();

        $res->assertJsonPath('data.user.app', 'artist')->assertJsonPath('data.user.role.id', 5);
        $this->assertDatabaseHas('users', ['mobile' => $mobile, 'role_id' => 5, 'verified_status' => 0, 'active' => 1]);
        $this->assertNotNull(User::where('mobile', $mobile)->value('regno'));
    }

    public function test_forgot_password_answer_does_not_reveal_accounts(): void
    {
        $unknown = $this->mobile('POST', 'auth/forgot-password', null, ['email' => 'no.such.user@example.org'] + $this->solvedCaptcha())
            ->assertOk()->json('message');
        $this->assertStringStartsWith('If this email address is registered', $unknown);

        $this->mobile('POST', 'auth/forgot-password', null, ['email' => 'no.such.user@example.org', 'captcha' => 'x', 'captcha_key' => 'y'])
            ->assertStatus(422)->assertJsonValidationErrors(['captcha']);
    }

    public function test_reset_password_rejects_an_invalid_link(): void
    {
        $email = User::query()->whereNotNull('email')->value('email');
        $this->mobile('POST', 'auth/reset-password', null, ['email' => $email, 'token' => 'not-a-real-token', 'password' => 'Secret#123', 'password_confirmation' => 'Secret#123'])
            ->assertStatus(422)->assertJsonPath('code', 'invalid_reset_link');
    }
}
