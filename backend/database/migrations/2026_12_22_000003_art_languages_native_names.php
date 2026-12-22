<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** Language names as the Bhashini translation widget shows them: English name (native script). */
return new class extends Migration
{
    /** iso_code => [plain name, Bhashini label] */
    private const NAMES = [
        'en'  => ['English', 'English'],
        'as'  => ['Assamese', 'Assamese (অসমীয়া)'],
        'bn'  => ['Bengali', 'Bengali (বাংলা)'],
        'brx' => ['Bodo', 'Bodo (बड़ो)'],
        'doi' => ['Dogri', 'Dogri (डोगरी)'],
        'kok' => ['Konkani', 'Goan Konkani (गोवा कोंकणी)'],
        'gu'  => ['Gujarati', 'Gujarati (ગુજરાતી)'],
        'hi'  => ['Hindi', 'Hindi (हिन्दी)'],
        'kn'  => ['Kannada', 'Kannada (ಕನ್ನಡ)'],
        'ks'  => ['Kashmiri', 'Kashmiri (कश्मीरी)'],
        'mai' => ['Maithili', 'Maithili (मैथिली)'],
        'ml'  => ['Malayalam', 'Malayalam (മലയാളം)'],
        'mni' => ['Manipuri', 'Manipuri (মণিপুরী)'],
        'mr'  => ['Marathi', 'Marathi (मराठी)'],
        'ne'  => ['Nepali', 'Nepali (नेपाली)'],
        'or'  => ['Odia', 'Odia (ଓଡ଼ିଆ)'],
        'pa'  => ['Punjabi', 'Punjabi (ਪੰਜਾਬੀ)'],
        'sa'  => ['Sanskrit', 'Sanskrit (संस्कृत)'],
        'sat' => ['Santali', 'Santali (संताली)'],
        'sd'  => ['Sindhi', 'Sindhi (سنڌي)'],
        'ta'  => ['Tamil', 'Tamil (தமிழ்)'],
        'te'  => ['Telugu', 'Telugu (తెలుగు)'],
        'ur'  => ['Urdu', 'Urdu (اردو)'],
    ];

    public function up(): void
    {
        foreach (self::NAMES as $iso => [, $label]) {
            DB::table('art_languages')->where('iso_code', $iso)->update(['name' => $label, 'updated_at' => now()]);
        }
    }

    public function down(): void
    {
        foreach (self::NAMES as $iso => [$plain]) {
            DB::table('art_languages')->where('iso_code', $iso)->update(['name' => $plain, 'updated_at' => now()]);
        }
    }
};
