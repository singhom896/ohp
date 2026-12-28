<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Shorter sidebar for every role: related pages are grouped under parent menus.
 *
 *   Artist / Group / Organisation (5, 6, 7)
 *     Dashboard · My Profile (My Application, Registration Card, Members / My Artist Groups)
 *     · Opportunities (Find, Saved, Booking Requests) · My Performances (My Calendar,
 *     Confirmed Performances, Engagement History) · Privacy & Data Settings
 *   Engagement Partner (11)
 *     Dashboard · Find Artists (Search Artists, Shortlisted Artists)
 *     · Engagements (My Opportunities, Engagement Requests, Bookings & History)
 *   Admin / Ministry / ZCC / Cultural Centre (1, 2, 3, 8, 12)
 *     "Event Management" becomes "Events & Workshops" and also holds Manage Workshops and
 *     Announcements; new "Bookings & Partners" holds Booking Management and Engagement Partners.
 *
 * A module has one parent for every role, so each parent is granted to every role that can
 * see one of its children (the menu hides children whose parent the role cannot view).
 * Modules are found by page_url (parents by name): ids differ between databases.
 */
return new class extends Migration
{
    private const ARTISTS = [5, 6, 7];
    private const PARTNER = [11];
    private const STAFF = [1, 2, 8, 12];

    /** New parents: name => [icon, position, roles, children (page_url => position)]. */
    private const NEW_PARENTS = [
        'My Profile'          => ['bi bi-person-badge', 2, self::ARTISTS, ['/application' => 1, '/registration-card' => 2, '/group-members' => 3, '/my-groups' => 4]],
        'Opportunities'       => ['bi bi-briefcase', 3, self::ARTISTS, ['/opportunities' => 1, '/saved-opportunities' => 2, '/booking-requests' => 3]],
        'My Performances'     => ['bi bi-calendar2-check', 4, self::ARTISTS, ['/calendar' => 1, '/performances' => 2, '/engagement-history' => 3]],
        'Find Artists'        => ['bi bi-search', 2, self::PARTNER, ['/find-artists' => 1, '/shortlist' => 2]],
        'Engagements'         => ['bi bi-send-check', 3, self::PARTNER, ['/requirements' => 1, '/engagements' => 2, '/partner-bookings' => 3]],
        'Bookings & Partners' => ['bi bi-calendar2-check', 3, self::STAFF, ['/bookings' => 1, '/engagement-partners' => 2]],
    ];

    /** Top-level order of the existing staff menus: name or page_url => position. */
    private const STAFF_ORDER = [
        'Artist Management' => 2, 'Events & Workshops' => 4, '/reports' => 5, 'Data Management' => 6,
        'CMS Management' => 7, 'User Management' => 8, 'Administration' => 9,
    ];

    public function up(): void
    {
        $now = now();

        foreach (self::NEW_PARENTS as $name => [$icon, $position, $roles, $children]) {
            $parentId = $this->parent($name) ?? $this->createParent($name, $icon, $position);
            foreach ($roles as $roleId) {
                DB::table('permissions')->updateOrInsert(
                    ['role_id' => $roleId, 'module_id' => $parentId],
                    ['can_view' => 1, 'can_create' => 0, 'can_edit' => 0, 'can_delete' => 0, 'created_at' => $now, 'updated_at' => $now],
                );
            }
            foreach ($children as $url => $childPosition) {
                DB::table('modules')->where('page_url', $url)->update(['parent_id' => $parentId, 'position' => $childPosition, 'updated_at' => $now]);
            }
        }

        $events = $this->parent('Event Management');
        if ($events) {
            DB::table('modules')->where('module_id', $events)->update(['module_name' => 'Events & Workshops', 'updated_at' => $now]);
            DB::table('modules')->where('page_url', '/event')->update(['position' => 1, 'updated_at' => $now]);
            DB::table('modules')->where('page_url', '/workshops')->update(['parent_id' => $events, 'position' => 2, 'updated_at' => $now]);
            DB::table('modules')->where('page_url', '/announcements')->update(['parent_id' => $events, 'position' => 3, 'updated_at' => $now]);
        }

        foreach (self::STAFF_ORDER as $key => $position) {
            DB::table('modules')->whereNull('parent_id')->where(str_starts_with($key, '/') ? 'page_url' : 'module_name', $key)
                ->update(['position' => $position, 'updated_at' => $now]);
        }
    }

    public function down(): void
    {
        $now = now();
        foreach (self::NEW_PARENTS as $name => [, , , $children]) {
            DB::table('modules')->whereIn('page_url', array_keys($children))->update(['parent_id' => null, 'updated_at' => $now]);
            if ($id = $this->parent($name)) {
                DB::table('permissions')->where('module_id', $id)->delete();
                DB::table('modules')->where('module_id', $id)->delete();
            }
        }
        DB::table('modules')->whereIn('page_url', ['/workshops', '/announcements'])->update(['parent_id' => null, 'updated_at' => $now]);
        DB::table('modules')->whereNull('parent_id')->where('module_name', 'Events & Workshops')->where('page_url', '#')
            ->update(['module_name' => 'Event Management', 'updated_at' => $now]);

        // Positions before this migration.
        foreach (['/application' => 2, '/registration-card' => 8, '/group-members' => 2, '/my-groups' => 2, '/opportunities' => 3,
            '/saved-opportunities' => 6, '/booking-requests' => 4, '/calendar' => 5, '/performances' => 5, '/engagement-history' => 7,
            '/find-artists' => 4, '/shortlist' => 5, '/requirements' => 3, '/engagements' => 6, '/partner-bookings' => 7,
            '/bookings' => 3, '/engagement-partners' => 3, '/workshops' => 11, '/announcements' => 9, '/reports' => 8] as $url => $position) {
            DB::table('modules')->where('page_url', $url)->update(['position' => $position, 'updated_at' => $now]);
        }
        foreach (['Artist Management' => 2, 'Event Management' => 3, 'Data Management' => 4, 'CMS Management' => 5,
            'User Management' => 6, 'Administration' => 7] as $name => $position) {
            DB::table('modules')->whereNull('parent_id')->where('module_name', $name)->update(['position' => $position, 'updated_at' => $now]);
        }
    }

    /** Top-level group heading (page_url '#') with this name. */
    private function parent(string $name): ?int
    {
        $id = DB::table('modules')->whereNull('parent_id')->where('page_url', '#')->where('module_name', $name)->value('module_id');

        return $id === null ? null : (int) $id;
    }

    private function createParent(string $name, string $icon, int $position): int
    {
        $moduleId = (int) DB::table('modules')->max('module_id') + 1;
        DB::table('modules')->insert([
            'module_id' => $moduleId, 'parent_id' => null, 'module_name' => $name, 'page_url' => '#',
            'position' => $position, 'icon_name' => $icon, 'active' => 1, 'created_by' => 1,
            'created_at' => now(), 'updated_at' => now(),
        ]);

        return $moduleId;
    }
};
