<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Keeps only the languages offered by the Bhashini translation widget
 * (English + the 22 scheduled languages of India) in art_languages, and
 * removes every other language, including from the comma-separated
 * language lists saved on artist records.
 */
return new class extends Migration
{
    private const INDIA = 104;

    /** iso_code => name */
    private const LANGUAGES = [
        'en'  => 'English',
        'as'  => 'Assamese',
        'bn'  => 'Bengali',
        'brx' => 'Bodo',
        'doi' => 'Dogri',
        'kok' => 'Konkani',
        'gu'  => 'Gujarati',
        'hi'  => 'Hindi',
        'kn'  => 'Kannada',
        'ks'  => 'Kashmiri',
        'mai' => 'Maithili',
        'ml'  => 'Malayalam',
        'mni' => 'Manipuri',
        'mr'  => 'Marathi',
        'ne'  => 'Nepali',
        'or'  => 'Odia',
        'pa'  => 'Punjabi',
        'sa'  => 'Sanskrit',
        'sat' => 'Santali',
        'sd'  => 'Sindhi',
        'ta'  => 'Tamil',
        'te'  => 'Telugu',
        'ur'  => 'Urdu',
    ];

    /** Columns holding comma-separated art_languages ids. */
    private const CSV_COLUMNS = [
        ['artist_registrations', 'language_id'],
        ['artist_registrations', 'spoken_language_id'],
        ['artist_group_details', 'language_id'],
        ['artist_institution_details', 'language_id'],
    ];

    public function up(): void
    {
        DB::transaction(function () {
            $now = now();

            foreach (self::LANGUAGES as $iso => $name) {
                $row = DB::table('art_languages')->where('iso_code', $iso)->orderBy('id')->first();
                $values = ['name' => $name, 'country_id' => self::INDIA, 'status' => 1, 'updated_at' => $now];
                if ($row) {
                    DB::table('art_languages')->where('id', $row->id)->update($values);
                } else {
                    DB::table('art_languages')->insert($values + ['iso_code' => $iso, 'created_at' => $now]);
                }
            }

            $keep = DB::table('art_languages')
                ->whereIn('iso_code', array_keys(self::LANGUAGES))
                ->where('country_id', self::INDIA)
                ->pluck('id')->map(fn ($id) => (int) $id)->all();
            $keepSet = array_flip($keep);

            foreach (self::CSV_COLUMNS as [$table, $column]) {
                DB::table($table)->whereNotNull($column)->where($column, '!=', '')
                    ->select('id', $column)->orderBy('id')
                    ->each(function ($r) use ($table, $column, $keepSet) {
                        $ids = array_filter(array_map('trim', explode(',', (string) $r->$column)), 'strlen');
                        $kept = array_values(array_filter($ids, fn ($i) => isset($keepSet[(int) $i])));
                        if (count($kept) !== count($ids)) {
                            DB::table($table)->where('id', $r->id)
                                ->update([$column => $kept ? implode(',', $kept) : null]);
                        }
                    });
            }

            // Single-id columns: clear references to languages being removed.
            foreach ([['booking_requirements', 'language_id'], ['booking_requirement_slots', 'language_id'], ['events', 'lang_id']] as [$table, $column]) {
                DB::table($table)->whereNotNull($column)->whereNotIn($column, $keep)->update([$column => null]);
            }

            DB::table('art_languages')->whereNotIn('id', $keep)->delete();
        });
    }

    public function down(): void
    {
        // Deleted languages are not restored.
    }
};
