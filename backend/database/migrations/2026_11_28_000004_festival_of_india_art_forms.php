<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Art forms = the seven categories of the Ministry's "Guidelines for empanelment of
 * artists/groups for performing in Festivals of India abroad", in the guideline order.
 *
 * Every stored reference (artist profiles, groups, organisations, booking requirements,
 * profile revision snapshots) is remapped to the new rows, then the old rows are removed.
 * Categories without sub-categories (Contemporary Dance, Theatre, Exhibitions) take no
 * "specific art form".
 */
return new class extends Migration
{
    private const INDIA = 104;

    /** [category, description, [sub-categories]] in the guideline order (I-VII). */
    private const TREE = [
        ['Classical & Traditional Dance Form', 'Indian classical and traditional dance forms.',
            ['Kathak', 'Odissi', 'Bharatnatyam', 'Kuchipudi', 'Kathakali', 'Manipuri', 'Mohiniyattam', 'Chhau', 'Sattriya', 'Yakshgana']],
        ['Modern Experimental/Contemporary Dance', 'Modern, experimental and contemporary dance.', []],
        ['Classical Music', 'Hindustani and Carnatic classical music, vocal and instrumental.',
            ['Hindustani Vocal', 'Hindustani Instrumental', 'Carnatic Vocal', 'Carnatic Instrumental']],
        ['Semi-classical, Light, Modern Music', 'Semi-classical, light, devotional and modern music.',
            ['Thumri/Dadra/Kajri, Ghazal, Geet, Bhajan, Sufi etc.', 'Qawali', 'Devotional', 'Rabindra Sangeet',
             'Fusion/Jugalbandi/Talvadhya', 'Orchestra/Choral', 'Rock Band/Jazz', 'Others']],
        ['Theatre', 'Theatre and dramatic performance.', []],
        ['Folk Art', 'Folk music, dance, theatre and puppetry traditions.',
            ['Folk Music', 'Folk Dance', 'Folk Theatre/Nautanki', 'Puppetry']],
        ['Exhibitions', 'Curated exhibitions.', []],
    ];

    /** Old category id => new category name (null = no equivalent). */
    private const OLD_TOP = [
        1 => 'Classical & Traditional Dance Form', 2 => 'Classical Music', 3 => 'Folk Art', 4 => 'Theatre',
        5 => 'Exhibitions', 6 => 'Exhibitions', 7 => null, 8 => null,
    ];

    /** Old sub-category id => [new category, new sub-category or null]. */
    private const OLD_SUB = [
        10 => ['Classical & Traditional Dance Form', 'Kathak'],
        11 => ['Classical & Traditional Dance Form', 'Bharatnatyam'],
        12 => ['Classical & Traditional Dance Form', 'Odissi'],
        13 => ['Classical & Traditional Dance Form', 'Kuchipudi'],
        14 => ['Classical & Traditional Dance Form', 'Manipuri'],
        15 => ['Classical & Traditional Dance Form', 'Mohiniyattam'],
        16 => ['Classical & Traditional Dance Form', 'Sattriya'],
        29 => ['Classical & Traditional Dance Form', 'Chhau'],
        17 => ['Classical Music', 'Hindustani Vocal'],
        19 => ['Classical Music', 'Hindustani Vocal'],
        20 => ['Classical Music', 'Hindustani Vocal'],
        23 => ['Classical Music', 'Hindustani Vocal'],
        22 => ['Classical Music', 'Hindustani Instrumental'],
        18 => ['Classical Music', 'Carnatic Vocal'],
        21 => ['Semi-classical, Light, Modern Music', 'Thumri/Dadra/Kajri, Ghazal, Geet, Bhajan, Sufi etc.'],
        51 => ['Semi-classical, Light, Modern Music', 'Thumri/Dadra/Kajri, Ghazal, Geet, Bhajan, Sufi etc.'],
        24 => ['Folk Art', 'Folk Dance'], 25 => ['Folk Art', 'Folk Dance'], 26 => ['Folk Art', 'Folk Dance'],
        27 => ['Folk Art', 'Folk Dance'], 28 => ['Folk Art', 'Folk Dance'], 31 => ['Folk Art', 'Folk Dance'],
        30 => ['Folk Art', 'Folk Music'],
        33 => ['Folk Art', 'Folk Theatre/Nautanki'],
        35 => ['Folk Art', 'Puppetry'],
        32 => ['Theatre', null], 34 => ['Theatre', null], 36 => ['Theatre', null],
        37 => ['Exhibitions', null], 38 => ['Exhibitions', null], 39 => ['Exhibitions', null], 40 => ['Exhibitions', null],
        41 => ['Exhibitions', null], 42 => ['Exhibitions', null], 43 => ['Exhibitions', null], 44 => ['Exhibitions', null],
        45 => ['Exhibitions', null], 46 => ['Exhibitions', null], 47 => ['Exhibitions', null], 48 => ['Exhibitions', null],
        49 => ['Exhibitions', null],
    ];

    private array $top = [];   // new category name => id
    private array $sub = [];   // "category|sub" => id

    public function up(): void
    {
        if (! Schema::hasColumn('art_forms', 'sort_order')) {
            Schema::table('art_forms', function (Blueprint $t) {
                $t->integer('sort_order')->default(1000);
            });
        }

        DB::transaction(function () {
            $oldIds = DB::table('art_forms')->pluck('id')->all();
            $now = now();

            foreach (self::TREE as $i => [$name, $description, $children]) {
                $parentId = DB::table('art_forms')->insertGetId([
                    'parent_id' => 0, 'country_id' => self::INDIA, 'name' => $name, 'description' => $description,
                    'status' => 1, 'sort_order' => ($i + 1) * 10, 'created_at' => $now, 'updated_at' => $now,
                ]);
                $this->top[$name] = $parentId;
                foreach ($children as $j => $child) {
                    $this->sub["$name|$child"] = DB::table('art_forms')->insertGetId([
                        'parent_id' => $parentId, 'country_id' => self::INDIA, 'name' => $child, 'description' => null,
                        'status' => 1, 'sort_order' => ($j + 1) * 10, 'created_at' => $now, 'updated_at' => $now,
                    ]);
                }
            }

            // Individual artists: category + specific art form.
            foreach (DB::table('artist_registrations')->get(['id', 'art_form_id', 'subgenre_id']) as $r) {
                [$cat, $sub] = $this->pair($r->art_form_id, $r->subgenre_id);
                DB::table('artist_registrations')->where('id', $r->id)->update(['art_form_id' => $cat, 'subgenre_id' => $sub]);
            }

            // Booking requirements: same pair.
            foreach (DB::table('booking_requirements')->get(['id', 'art_form_id', 'sub_art_form_id']) as $r) {
                [$cat, $sub] = $this->pair($r->art_form_id, $r->sub_art_form_id);
                DB::table('booking_requirements')->where('id', $r->id)->update(['art_form_id' => $cat, 'sub_art_form_id' => $sub]);
            }

            // Groups / organisations: comma-separated category ids (+ a primary one for groups).
            foreach (DB::table('artist_group_details')->get(['id', 'art_form_id', 'primary_art_form_id']) as $r) {
                DB::table('artist_group_details')->where('id', $r->id)->update([
                    'art_form_id' => $this->csv($r->art_form_id),
                    'primary_art_form_id' => $r->primary_art_form_id ? $this->topId($r->primary_art_form_id) : null,
                ]);
            }
            foreach (DB::table('artist_institution_details')->get(['id', 'art_form_id']) as $r) {
                DB::table('artist_institution_details')->where('id', $r->id)->update(['art_form_id' => $this->csv($r->art_form_id)]);
            }

            // Profile revision snapshots (history shown in the console).
            foreach (DB::table('artist_profile_revisions')->get(['id', 'snapshot']) as $r) {
                $snap = json_decode($r->snapshot, true);
                $v = $snap['values'] ?? null;
                if (! is_array($v)) {
                    continue;
                }
                if (array_key_exists('art_form_id', $v)) {
                    $subOld = ($v['subgenre_id'] ?? '') === 'other' ? null : ($v['subgenre_id'] ?? null);
                    [$cat, $sub] = $this->pair($v['art_form_id'] ?: null, $subOld ?: null);
                    $v['art_form_id'] = $cat ? (string) $cat : '';
                    if (($v['subgenre_id'] ?? '') !== 'other') {
                        $v['subgenre_id'] = $sub ? (string) $sub : '';
                    }
                }
                if (! empty($v['primary_art_form_id'])) {
                    $v['primary_art_form_id'] = (string) ($this->topId($v['primary_art_form_id']) ?? '');
                }
                foreach (['other_art_form_ids', 'art_form_ids'] as $k) {
                    if (isset($v[$k]) && is_array($v[$k])) {
                        $v[$k] = array_values(array_unique(array_filter(array_map(fn ($id) => $this->topId($id), $v[$k]))));
                    }
                }
                $snap['values'] = $v;
                DB::table('artist_profile_revisions')->where('id', $r->id)->update(['snapshot' => json_encode($snap)]);
            }

            DB::table('art_forms')->whereIn('id', $oldIds)->delete();
        });
    }

    /** New [category id, sub id] for an old pair. */
    private function pair(mixed $oldCat, mixed $oldSub): array
    {
        if ($oldSub && isset(self::OLD_SUB[(int) $oldSub])) {
            [$cat, $sub] = self::OLD_SUB[(int) $oldSub];

            return [$this->top[$cat], $sub ? $this->sub["$cat|$sub"] : null];
        }

        return [$oldCat ? $this->topId($oldCat) : null, null];
    }

    private function topId(mixed $old): ?int
    {
        $name = self::OLD_TOP[(int) $old] ?? null;

        return $name ? $this->top[$name] : null;
    }

    private function csv(?string $value): ?string
    {
        if ($value === null || trim($value) === '') {
            return $value;
        }
        $ids = array_unique(array_filter(array_map(fn ($id) => $this->topId(trim($id)), explode(',', $value))));

        return $ids ? implode(',', $ids) : null;
    }

    public function down(): void
    {
        // One-way data change: restore from the SQL backup taken before running it.
        throw new RuntimeException('Restore art forms from the backup (storage/app/backups/backup-art-forms-2026-11-28.sql).');
    }
};
