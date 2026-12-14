<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Header mega menu: the introduction shown beside the links of a top-level menu
 * that has child menus (menu_items.description / icon, Administration -> Menus).
 * Fills the three current drop-downs; only where nothing is set yet.
 */
return new class extends Migration
{
    private const INTROS = [
        'About Us'  => ['bi-info-circle', "The Ministry of Culture's portal connecting Indian artists with opportunities to perform."],
        'Resources' => ['bi-journal-text', 'Workshops, updates and answers to help artists and organisers.'],
        'Media'     => ['bi-camera-video', "Artists and events bringing India's heritage to the stage."],
    ];

    public function up(): void
    {
        foreach (self::INTROS as $title => [$icon, $description]) {
            DB::table('menu_items')->where('title', $title)
                ->where(fn ($q) => $q->whereNull('parent_id')->orWhere('parent_id', 0))
                ->whereNull('description')
                ->update(['icon' => $icon, 'description' => $description]);
        }
    }

    public function down(): void
    {
        foreach (self::INTROS as $title => [$icon, $description]) {
            DB::table('menu_items')->where('title', $title)->where('description', $description)
                ->update(['icon' => null, 'description' => null]);
        }
    }
};
