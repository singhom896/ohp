<?php

namespace App\Http\Controllers\Mobile\V1\Console;

use App\Http\Controllers\Mobile\V1\MobileController;
use App\Models\Module;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\RegistrationNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Throwable;

/**
 * Roles, role permissions and staff accounts on the phone (mobile API only).
 *
 *   GET   console/permissions?role_id=        modules with view/create/edit/delete for a role
 *   PATCH console/permissions                 { role_id, module_id | all_modules, permission, status }
 *   POST  console/roles ; POST console/roles/{id} ; PATCH console/roles/{id}/status
 *   GET   console/users/options ; GET console/users/{id}
 *   POST  console/users ; POST console/users/{id}
 *
 * Writes the same tables as the web console (roles, permissions, users), which
 * the shared `api.permission` middleware reads. A staff account created here
 * gets a random password and an email to set its own; no default password.
 */
class AccessController extends MobileController
{
    private const FLAGS = ['can_view', 'can_create', 'can_edit', 'can_delete'];

    /** Never managed under Users: Super Admin and the self-registered artist accounts. */
    private const HIDDEN_ROLES = [1, 5, 6, 7];

    // ------------------------------------------------------------ permissions

    public function permissions(Request $request): JsonResponse
    {
        $roles = Role::query()->where('active', 1)->orderBy('role_id')->get(['id', 'role_id', 'name']);
        $roleId = $request->integer('role_id') ?: null;
        $items = [];

        if ($roleId) {
            $role = Role::query()->where('role_id', $roleId)->first();
            if (! $role) {
                return $this->fail('Role not found.', 404, 'http_404');
            }
            $items = DB::table('modules as m')
                ->leftJoin('permissions as p', fn ($j) => $j->on('p.module_id', '=', 'm.module_id')->where('p.role_id', '=', $role->id))
                ->leftJoin('modules as parent', 'parent.module_id', '=', 'm.parent_id')
                ->where('m.active', 1)
                ->orderByRaw('COALESCE(parent.position, m.position)')
                ->orderByRaw('CASE WHEN m.parent_id IS NULL THEN 0 ELSE 1 END')
                ->orderBy('m.position')
                ->get(['m.module_id', 'm.module_name', 'm.page_url', 'm.parent_id', 'parent.module_name as parent_name',
                    'p.can_view', 'p.can_create', 'p.can_edit', 'p.can_delete'])
                ->map(fn ($r) => [
                    'module_id' => (int) $r->module_id,
                    'name' => $r->module_name,
                    'page_url' => $r->page_url,
                    'parent' => $r->parent_name,
                    'view' => (bool) $r->can_view,
                    'create' => (bool) $r->can_create,
                    'edit' => (bool) $r->can_edit,
                    'delete' => (bool) $r->can_delete,
                ]);
        }

        return $this->ok([
            'roles' => $roles->map(fn ($r) => ['id' => (int) $r->role_id, 'name' => $r->name]),
            'selected_role' => $roleId,
            'items' => $items,
            'can_edit' => $this->can('/permissions', 'edit'),
        ]);
    }

    public function updatePermission(Request $request): JsonResponse
    {
        $data = $request->validate([
            'role_id' => ['required', 'integer', 'exists:roles,role_id'],
            'module_id' => ['nullable', 'required_without:all_modules', 'integer', 'exists:modules,module_id'],
            'all_modules' => ['nullable', 'boolean'],
            'permission' => ['required', Rule::in([...self::FLAGS, 'all'])],
            'status' => ['required', 'boolean'],
        ]);

        $role = Role::query()->where('role_id', $data['role_id'])->firstOrFail();
        // Never let the signed-in user remove their own access to this screen.
        if ((int) $role->id === (int) $request->user()->role->id && ! $data['status']
            && in_array($data['permission'], ['can_view', 'can_edit', 'all'], true)) {
            $own = Module::query()->where('page_url', '/permissions')->value('module_id');
            if (! empty($data['all_modules']) || (int) ($data['module_id'] ?? 0) === (int) $own) {
                return $this->fail('You cannot remove your own role\'s access to Permissions.', 422, 'self_lockout');
            }
        }

        $status = (int) $data['status'];
        $flags = $data['permission'] === 'all' ? self::FLAGS : [$data['permission']];
        $moduleIds = ! empty($data['all_modules'])
            ? Module::query()->where('active', 1)->pluck('module_id')->all()
            : [(int) $data['module_id']];

        DB::transaction(function () use ($moduleIds, $role, $flags, $status) {
            foreach ($moduleIds as $moduleId) {
                $p = Permission::query()->firstOrCreate(['role_id' => $role->id, 'module_id' => $moduleId], array_fill_keys(self::FLAGS, 0));
                foreach ($flags as $flag) {
                    $p->{$flag} = $status;
                }
                $p->save();
            }
        });

        return $this->ok(['status' => (bool) $status],
            count($moduleIds) > 1 ? 'Permission updated for all modules.' : 'Permission updated.');
    }

    // ------------------------------------------------------------------ roles

    public function storeRole(Request $request): JsonResponse
    {
        return $this->saveRole($request, null);
    }

    public function updateRole(Request $request, int $id): JsonResponse
    {
        $role = Role::query()->where('role_id', $id)->first();

        return $role ? $this->saveRole($request, $role) : $this->fail('Role not found.', 404, 'http_404');
    }

    /** "2FA (Login)" switch of a role, as the web: OTP after the password for every user of the role. */
    public function roleTwoFactor(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $role = Role::query()->where('role_id', $id)->first();
        if (! $role) {
            return $this->fail('Role not found.', 404, 'http_404');
        }
        $role->two_factor_login = (bool) $data['status'];
        $role->save();

        return $this->ok(['status' => (int) $role->two_factor_login], $role->two_factor_login
            ? "Two-step login (OTP) is now required for {$role->name} users."
            : "Two-step login (OTP) is turned off for {$role->name} users.");
    }

    public function roleStatus(Request $request, int $id): JsonResponse
    {
        $data = $request->validate(['status' => ['required', 'boolean']]);
        $role = Role::query()->where('role_id', $id)->first();
        if (! $role) {
            return $this->fail('Role not found.', 404, 'http_404');
        }
        if ($id === 1 && ! $data['status']) {
            return $this->fail('The Super Admin role cannot be deactivated.', 422, 'validation_error');
        }
        if ($id === (int) $request->user()->role_id && ! $data['status']) {
            return $this->fail('You cannot deactivate your own role.', 422, 'validation_error');
        }
        $role->active = (int) $data['status'];
        $role->save();

        return $this->ok(['active' => (bool) $role->active], $role->active ? 'Role activated.' : 'Role deactivated.');
    }

    private function saveRole(Request $request, ?Role $role): JsonResponse
    {
        $data = $request->validate([
            'role_id' => ['required', 'integer', 'min:1', Rule::unique('roles', 'role_id')->ignore($role?->id)],
            'name' => ['required', 'string', 'max:100', 'regex:/^[a-zA-Z\s]+$/'],
            'status' => ['required', 'boolean'],
        ], [
            'role_id.unique' => 'This Role ID is already in use.',
            'name.regex' => 'The role name can contain letters and spaces only.',
        ]);
        if ($role && (int) $role->role_id === 1 && ! $data['status']) {
            return $this->fail('The Super Admin role cannot be deactivated.', 422, 'validation_error');
        }
        if ($role && (int) $role->role_id !== (int) $data['role_id'] && User::query()->where('role_id', $role->role_id)->exists()) {
            return $this->fail('The Role ID cannot change while users have this role.', 422, 'validation_error', [
                'role_id' => ['The Role ID cannot change while users have this role.'],
            ]);
        }

        $values = ['role_id' => (int) $data['role_id'], 'name' => trim($data['name']), 'active' => (int) $data['status']];
        if ($role) {
            $role->update($values);

            return $this->ok(['id' => (int) $role->role_id], 'Role updated.');
        }
        $role = Role::query()->create($values);

        return $this->ok(['id' => (int) $role->role_id], 'Role created.', 201);
    }

    // ------------------------------------------------------------ staff users

    public function userOptions(): JsonResponse
    {
        return $this->ok([
            'roles' => $this->assignableRoles()->get(['role_id as id', 'name']),
            'countries' => DB::table('countries')->where('status', 1)->orderBy('name')->get(['id', 'name']),
            'regions' => DB::table('art_regions')->where('status', 1)->orderBy('name')->get(['id', 'name', 'country_id']),
            'genders' => collect(genderOptions())->map(fn ($l, $v) => ['id' => (string) $v, 'name' => $l])->values(),
        ]);
    }

    public function showUser(int $id): JsonResponse
    {
        $u = User::query()->whereNotIn('role_id', self::HIDDEN_ROLES)->find($id);
        if (! $u) {
            return $this->fail('User not found.', 404, 'http_404');
        }

        return $this->ok(['item' => [
            'id' => $u->id, 'regno' => $u->regno,
            'firstname' => $u->firstname, 'lastname' => $u->lastname, 'email' => $u->email, 'mobile' => $u->mobile,
            'gender' => $u->gender !== null ? (string) $u->gender : null, 'role_id' => (int) $u->role_id,
            'country_id' => $u->country_id ? (int) $u->country_id : null, 'region_id' => $u->region_id ? (int) $u->region_id : null,
            'city' => $u->city, 'designation' => $u->designation, 'address' => $u->address, 'pincode' => $u->pincode,
            'active' => (int) $u->active === 1,
        ]]);
    }

    public function storeUser(Request $request): JsonResponse
    {
        return $this->saveUser($request, null);
    }

    public function updateUser(Request $request, int $id): JsonResponse
    {
        $u = User::query()->whereNotIn('role_id', self::HIDDEN_ROLES)->find($id);

        return $u ? $this->saveUser($request, $u) : $this->fail('User not found.', 404, 'http_404');
    }

    private function saveUser(Request $request, ?User $user): JsonResponse
    {
        $data = $request->validate([
            'firstname' => ['required', 'string', 'max:100', 'regex:/^[a-zA-Z\s]+$/'],
            'lastname' => ['required', 'string', 'max:100', 'regex:/^[a-zA-Z\s]+$/'],
            'email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user?->id)],
            'mobile' => ['required', 'digits:10'],
            'gender' => ['required', Rule::in(array_keys(genderOptions()))],
            'role_id' => ['required', Rule::in($this->assignableRoles()->pluck('role_id')->all())],
            'country_id' => ['required', 'integer', Rule::exists('countries', 'id')->where('status', 1)],
            'region_id' => ['nullable', 'integer', Rule::exists('art_regions', 'id')->where('country_id', $request->input('country_id'))->where('status', 1)],
            'city' => ['required', 'string', 'max:255'],
            'designation' => ['nullable', 'string', 'max:255'],
            'address' => ['nullable', 'string', 'max:255'],
            'pincode' => ['nullable', 'string', 'max:55'],
            'status' => ['required', 'boolean'],
        ], [
            'firstname.regex' => 'First name can contain letters and spaces only.',
            'lastname.regex' => 'Last name can contain letters and spaces only.',
            'email.unique' => 'This email is already registered.',
            'mobile.digits' => 'The mobile number must be exactly 10 digits.',
            'role_id.in' => 'Please choose a valid role.',
            'region_id.exists' => 'Please select a region of the selected country.',
        ]);
        if ($user && $user->id === $request->user()->id && ! $data['status']) {
            return $this->fail('You cannot deactivate your own account.', 422, 'validation_error');
        }

        $first = trim($data['firstname']);
        $last = trim($data['lastname']);
        $values = [
            'role_id' => (int) $data['role_id'],
            'country_id' => $data['country_id'],
            'region_id' => $data['region_id'] ?? null,
            'firstname' => $first,
            'lastname' => $last,
            'full_name' => trim("$first $last"),
            'email' => mb_strtolower(trim($data['email'])),
            'mobile' => $data['mobile'],
            'gender' => $data['gender'],
            'city' => trim($data['city']),
            'designation' => $data['designation'] ?? null,
            'address' => $data['address'] ?? null,
            'pincode' => $data['pincode'] ?? null,
            'active' => (int) $data['status'],
        ];

        if ($user) {
            if (in_array((int) $values['role_id'], RegistrationNumber::CENTRE_ROLES, true)) {
                $values['regno'] = RegistrationNumber::formatZcc((int) $user->id, (int) $values['role_id']);
            }
            $user->forceFill($values + ['updated_by' => $request->user()->id])->save();

            return $this->ok(['id' => $user->id], 'User updated.');
        }

        $country = DB::table('countries')->where('id', $data['country_id'])->first();
        if (empty($country->alpha_3)) {
            return $this->fail('The selected country has no Alpha-3 code, so a registration number cannot be made.', 422, 'validation_error');
        }

        $user = DB::transaction(function () use ($values, $country, $request) {
            $lastSeq = DB::table('users')->whereNotNull('regno')->lockForUpdate()->pluck('regno')
                ->map(fn ($r) => preg_match('/-(\d+)$/', trim((string) $r), $m) ? (int) $m[1] : 0)->max() ?? 0;

            $user = new User;
            $user->forceFill($values + [
                'regno' => strtoupper(trim($country->alpha_3)).'-N-'.str_pad((string) ($lastSeq + 1), 5, '0', STR_PAD_LEFT),
                // Nobody knows this password: the user sets their own from the emailed link.
                'password' => Hash::make(Str::random(48)),
                'created_by' => $request->user()->id,
            ])->save();
            if (in_array((int) $values['role_id'], RegistrationNumber::CENTRE_ROLES, true)) {
                $user->forceFill(['regno' => RegistrationNumber::formatZcc((int) $user->id, (int) $values['role_id'])])->save();
            }

            return $user;
        });

        $sent = $this->sendSetPasswordLink($user);

        return $this->ok(['id' => $user->id, 'password_link_sent' => $sent],
            $sent ? 'User created. A link to set the password has been emailed to the user.'
                : 'User created, but the password email could not be sent. Ask the user to use "Forgot password".', 201);
    }

    private function sendSetPasswordLink(User $user): bool
    {
        try {
            $status = Password::broker()->sendResetLink(['email' => $user->email], function (User $u, string $token) {
                $url = rtrim((string) config('app.frontend_url'), '/').'/reset-password?'.http_build_query(['token' => $token, 'email' => $u->email]);
                // Email switched off (EMAIL_ENABLED=false): nothing is sent, as the web.
                if (! \App\Services\EmailService::enabled()) {
                    Log::info('Mobile: set-password email skipped: EMAIL_ENABLED=false', ['user_id' => $u->id]);

                    return;
                }
                Mail::to($u->email)->send(new \App\Mail\ResetPasswordLinkMail(
                    name: (string) ($u->full_name ?: 'User'),
                    url: $url,
                    minutes: (int) config('auth.passwords.users.expire', 60),
                ));
            });

            return $status === Password::RESET_LINK_SENT;
        } catch (Throwable $e) {
            Log::error('Mobile: set-password email failed', ['user_id' => $user->id, 'error' => $e->getMessage()]);

            return false;
        }
    }

    private function assignableRoles()
    {
        return Role::query()->where('active', 1)->whereNotIn('role_id', self::HIDDEN_ROLES)->orderBy('role_id');
    }
}
