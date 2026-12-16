<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/** Artist Awards: category (Akademi / Civilian / National / State & Other) and the awards missing from the list. */
return new class extends Migration
{
    private const INDIA = 104;

    private const AWARDS = [
        'Akademi Awards' => [
            'Sangeet Natak Akademi Award' => 'Recognition for contribution to performing arts',
            'Sangeet Natak Akademi Fellowship (Akademi Ratna)' => 'Highest honour of the Sangeet Natak Akademi for the performing arts',
            'Ustad Bismillah Khan Yuva Puraskar' => 'Sangeet Natak Akademi award for young artists of the performing arts',
            'Lalit Kala Akademi Award' => 'Recognition for contribution to visual arts',
            'Lalit Kala Akademi Fellowship (Lalit Kala Ratna)' => 'Highest honour of the Lalit Kala Akademi for the visual arts',
            'Sahitya Akademi Award' => 'Recognition for outstanding literary work',
            'Sahitya Akademi Fellowship' => 'Highest honour of the Sahitya Akademi for literature',
            'Sahitya Akademi Yuva Puraskar' => 'Sahitya Akademi award for young writers',
            'Sahitya Akademi Bal Sahitya Puraskar' => "Sahitya Akademi award for children's literature",
            'Sahitya Akademi Translation Prize' => 'Sahitya Akademi award for literary translation',
            'Sahitya Akademi Bhasha Samman' => 'Sahitya Akademi award for contribution to Indian languages and literature',
        ],
        'Civilian Awards' => [
            'Bharat Ratna' => 'Highest civilian award of India',
            'Padma Vibhushan' => 'Civilian award for exceptional and distinguished service',
            'Padma Bhushan' => 'Civilian award for distinguished service of high order',
            'Padma Shri' => 'Civilian award for distinguished contribution',
        ],
        'National Awards' => [
            'National Film Award' => 'Recognition for achievement in Indian cinema',
            'Dadasaheb Phalke Award' => 'Highest national award for contribution to Indian cinema',
            'Tagore Award for Cultural Harmony' => 'Government of India award for promoting cultural harmony',
            'Shilp Guru Award' => 'National award for master craftspersons of handicrafts',
            'National Handicrafts Award' => 'National award for outstanding craftsmanship in handicrafts',
            'Sant Kabir Award' => 'National award for outstanding handloom weavers',
            'National Handloom Award' => 'National award for excellence in handloom weaving',
            'Pradhan Mantri Rashtriya Bal Puraskar' => 'National award for children, including for art and culture',
        ],
        'State & Other Awards' => [
            'State Cultural Award' => 'Recognition for contribution to culture at state level',
            'Tansen Samman' => 'Madhya Pradesh Government award for Hindustani music',
            'Kalidas Samman' => 'Madhya Pradesh Government award for classical music, dance, theatre and plastic arts',
        ],
    ];

    public function up(): void
    {
        if (! Schema::hasColumn('art_award_masters', 'category')) {
            Schema::table('art_award_masters', function (Blueprint $t) {
                $t->string('category', 50)->default('State & Other Awards');
            });
        }

        foreach (self::AWARDS as $category => $awards) {
            foreach ($awards as $name => $description) {
                $row = DB::table('art_award_masters')->where('country_id', self::INDIA)->whereRaw('LOWER(name) = ?', [mb_strtolower($name)]);
                if ($row->exists()) {
                    $row->update(['category' => $category, 'updated_at' => now()]);
                } else {
                    DB::table('art_award_masters')->insert([
                        'country_id' => self::INDIA, 'category' => $category, 'name' => $name, 'description' => $description,
                        'status' => 1, 'created_at' => now(), 'updated_at' => now(),
                    ]);
                }
            }
        }
    }

    /** The added awards stay: artists may have chosen them. */
    public function down(): void
    {
        Schema::table('art_award_masters', function (Blueprint $t) {
            $t->dropColumn('category');
        });
    }
};
