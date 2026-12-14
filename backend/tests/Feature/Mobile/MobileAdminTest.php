<?php

namespace Tests\Feature\Mobile;

use App\Models\Role;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;

/**
 * Mobile content editing, role permissions, roles and staff accounts.
 *
 * Uploaded files go to a temporary public folder (never backend/public), and
 * only records created by the test are changed. Database work is rolled back.
 */
class MobileAdminTest extends MobileApiTestCase
{
    private string $publicDir;

    protected function setUp(): void
    {
        parent::setUp();
        $this->publicDir = sys_get_temp_dir().DIRECTORY_SEPARATOR.'ohp-mobile-test-'.uniqid();
        File::makeDirectory($this->publicDir, 0755, true);
        $this->app->usePublicPath($this->publicDir);
    }

    protected function tearDown(): void
    {
        File::deleteDirectory($this->publicDir);
        parent::tearDown();
    }

    public function test_banner_create_edit_delete_with_image(): void
    {
        $admin = $this->userOfRole(1);
        $this->mobile('POST', 'console/cms/banners', $admin, ['ordering' => 1, 'status' => 1])
            ->assertStatus(422)->assertJsonValidationErrors(['file']);

        $id = $this->post('/api/mobile/v1/console/cms/banners', [
            'title' => 'Mobile Test Banner', 'ordering' => 99990, 'status' => 1,
            'file' => UploadedFile::fake()->image('banner.jpg', 1200, 400),
        ], $this->bearer($admin))->assertCreated()->json('data.id');

        $item = $this->mobile('GET', "console/cms/banners/{$id}", $admin)->assertOk()->json('data.item');
        $this->assertSame('Mobile Test Banner', $item['title']);
        $this->assertTrue($item['status']);
        $url = DB::table('assets')->where('id', DB::table('banners')->where('id', $id)->value('assets_id'))->value('url');
        $this->assertFileExists($this->publicDir.'/'.$url, 'the image is stored under public_path()');

        $this->post("/api/mobile/v1/console/cms/banners/{$id}", ['title' => 'Mobile Test Banner Two', 'ordering' => 99990, 'status' => 0],
            $this->bearer($admin))->assertOk();
        $this->assertDatabaseHas('banners', ['id' => $id, 'title' => 'Mobile Test Banner Two', 'active' => 0]);

        $this->mobile('DELETE', "console/cms/banners/{$id}", $admin)->assertOk();
        $this->assertDatabaseMissing('banners', ['id' => $id]);
        $this->assertFileDoesNotExist($this->publicDir.'/'.$url);
    }

    public function test_document_link_and_testimonial_validation(): void
    {
        $admin = $this->userOfRole(1);
        $menu = DB::table('menu_items')->where('type', 3)->where('active', 1)->value('id');
        if ($menu) {
            $id = $this->mobile('POST', 'console/cms/documents', $admin, [
                'title' => 'Mobile Test Link', 'menu' => $menu, 'document_type' => 2, 'document_url' => 'https://example.org/report.pdf',
                'publish_start_date' => '2026-12-01T10:00', 'publish_end_date' => '2026-12-31T10:00', 'status' => 1,
            ])->assertCreated()->json('data.id');
            $this->assertDatabaseHas('documents', ['id' => $id, 'document_url' => 'https://example.org/report.pdf', 'assets_id' => null]);
        }
        $this->mobile('POST', 'console/cms/testimonials', $admin, ['name' => 'A1', 'testimonial' => '', 'sortorder' => 1, 'status' => 1])
            ->assertStatus(422)->assertJsonValidationErrors(['name', 'testimonial', 'photo']);
    }

    public function test_content_page_html_is_cleaned(): void
    {
        $admin = $this->userOfRole(1);
        $used = DB::table('contents')->pluck('menu_id')->filter()->all();
        $menu = DB::table('menu_items')->where('type', 2)->where('active', 1)->whereNotIn('id', $used)->value('id');
        // No free menu: edit an existing page instead (no files involved; rolled back).
        $existing = $menu ? null : DB::table('contents')->whereNotNull('menu_id')->first();
        $menu ??= $existing?->menu_id;
        $id = $this->mobile('POST', $existing ? "console/cms/content/{$existing->id}" : 'console/cms/content', $admin, [
            'title' => 'Mobile Test Page', 'menu' => $menu, 'status' => 0,
            'body' => '<p onclick="x()">Hello</p><script>alert(1)</script><a href="javascript:alert(1)">x</a>',
        ])->assertSuccessful()->json('data.id');
        $html = DB::table('contents')->where('id', $id)->value('content');
        $this->assertStringNotContainsString('<script', $html);
        $this->assertStringNotContainsString('onclick', $html);
        $this->assertStringNotContainsString('javascript:', $html);
        $this->assertStringContainsString('Hello', $html);
    }

    public function test_cms_edit_needs_the_module_permission(): void
    {
        $zcc = $this->userOfRole(8);
        $this->mobile('GET', 'console/cms/banners/options', $zcc)->assertStatus(403);
        $artist = $this->userOfRole(5);
        $this->mobile('POST', 'console/cms/banners', $artist, [])->assertStatus(403);
    }

    public function test_permission_matrix_read_and_toggle(): void
    {
        $admin = $this->userOfRole(1);
        $items = $this->mobile('GET', 'console/permissions?role_id=8', $admin)->assertOk()->json('data.items');
        $this->assertNotEmpty($items);
        $module = collect($items)->firstWhere('page_url', '/newsletter') ?? $items[0];

        $this->mobile('PATCH', 'console/permissions', $admin, ['role_id' => 8, 'module_id' => $module['module_id'], 'permission' => 'can_view', 'status' => ! $module['view']])
            ->assertOk();
        $role = Role::where('role_id', 8)->value('id');
        $this->assertDatabaseHas('permissions', ['role_id' => $role, 'module_id' => $module['module_id'], 'can_view' => (int) ! $module['view']]);
    }

    public function test_cannot_remove_own_access_to_permissions(): void
    {
        $admin = $this->userOfRole(1);
        $this->mobile('PATCH', 'console/permissions', $admin, ['role_id' => 1, 'all_modules' => true, 'permission' => 'all', 'status' => false])
            ->assertStatus(422)->assertJsonPath('code', 'self_lockout');
    }

    public function test_role_create_update_and_super_admin_guard(): void
    {
        $admin = $this->userOfRole(1);
        $next = (int) DB::table('roles')->max('role_id') + 1;
        $this->mobile('POST', 'console/roles', $admin, ['role_id' => $next, 'name' => 'Mobile Test Role', 'status' => true])->assertCreated();
        $this->mobile('POST', "console/roles/{$next}", $admin, ['role_id' => $next, 'name' => 'Mobile Test Role Two', 'status' => false])->assertOk();
        $this->assertDatabaseHas('roles', ['role_id' => $next, 'name' => 'Mobile Test Role Two', 'active' => 0]);
        $this->mobile('PATCH', 'console/roles/1/status', $admin, ['status' => false])->assertStatus(422);
    }

    public function test_staff_user_create_has_no_default_password(): void
    {
        $admin = $this->userOfRole(1);
        $options = $this->mobile('GET', 'console/users/options', $admin)->assertOk()->json('data');
        $country = DB::table('countries')->where('status', 1)->whereNotNull('alpha_3')->where('alpha_3', '!=', '')->value('id');
        $role = collect($options['roles'])->firstWhere('id', 2)['id'] ?? $options['roles'][0]['id'];

        $res = $this->mobile('POST', 'console/users', $admin, [
            'firstname' => 'Mobile', 'lastname' => 'Staff', 'email' => 'mobile.staff.test@example.org', 'mobile' => '9876501234',
            'gender' => '1', 'role_id' => $role, 'country_id' => $country, 'city' => 'Delhi', 'status' => true,
        ])->assertCreated();
        $user = User::find($res->json('data.id'));
        $this->assertNotNull($user->regno);
        $this->assertFalse(password_verify('Brics@26$P!', $user->password), 'no shared default password');
        $this->assertDatabaseHas('password_reset_tokens', ['email' => 'mobile.staff.test@example.org']);

        $this->mobile('GET', "console/users/{$user->id}", $admin)->assertOk()->assertJsonPath('data.item.email', 'mobile.staff.test@example.org');
        $this->mobile('POST', "console/users/{$user->id}", $admin, [
            'firstname' => 'Mobile', 'lastname' => 'Staffer', 'email' => 'mobile.staff.test@example.org', 'mobile' => '9876501234',
            'gender' => '2', 'role_id' => $role, 'country_id' => $country, 'city' => 'Delhi', 'status' => false,
        ])->assertOk();
        $this->assertDatabaseHas('users', ['id' => $user->id, 'lastname' => 'Staffer', 'active' => 0]);
    }

    public function test_cannot_deactivate_own_account(): void
    {
        $admin = $this->userOfRole(2);
        $this->mobile('PATCH', "console/users/{$admin->id}/status", $admin, ['status' => false])->assertStatus(422);
        $this->assertDatabaseHas('users', ['id' => $admin->id, 'active' => 1]);
    }
}
