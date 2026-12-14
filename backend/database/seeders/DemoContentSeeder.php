<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Dummy workshops for the website /workshop page (testing / demo).
 *
 *   php artisan db:seed --class=DemoContentSeeder
 *
 * Safe to re-run: a row is skipped when one with the same title exists.
 * Dates are relative to today, so there are always upcoming and past workshops.
 */
class DemoContentSeeder extends Seeder
{
    public function run(): void
    {
        $this->workshops();
    }

    private function workshops(): void
    {
        $today = Carbon::today();
        // title, description, art_form_ids (art form, sub art form), state, district, venue, start (days from today), days, seats, zcc
        $rows = [
            ['Kathak Intensive: Lucknow Gharana Techniques', 'A five-day intensive on tatkaar, chakkars and abhinaya of the Lucknow gharana, with a closing baithak performance by participants.', '59,60', 9, 137, 'North Central Zone Cultural Centre Auditorium, Civil Lines, Prayagraj', 6, 5, 30, 6],
            ['Hindustani Vocal Workshop: Raga and Bandish', 'Raga development, alaap and bandish singing for young vocalists. Participants should have at least two years of formal training.', '71,72', 7, 93, 'Kamani Auditorium, Copernicus Marg, New Delhi', 10, 3, 40, null],
            ['Bharatanatyam Margam Workshop', 'Learn the structure of a Bharatanatyam margam from alarippu to tillana, with sessions on nattuvangam and stage presentation.', '59,62', 31, 653, 'South Zone Cultural Centre, Egmore, Chennai', 14, 6, 25, 3],
            ['Folk Theatre and Nautanki Production Lab', 'Script, music and stagecraft of traditional Nautanki, ending with a short public performance by the participants.', '86,89', 9, 135, 'Sur Sadan, Agra', 18, 4, 35, 6],
            ['Puppetry for Storytellers', 'String and shadow puppetry: making simple puppets, manipulation techniques and building a short story for performance.', '86,90', 8, 102, 'Jawahar Kala Kendra Annexe, Ajmer', 21, 5, 20, 1],
            ['Kalaripayattu and Physical Theatre', 'Kalaripayattu movement vocabulary for performers: flexibility, breath and stage combat for dance and theatre artists.', '620,625', 30, 640, 'Kerala Kalamandalam Extension Centre, Ernakulam', 25, 4, 24, 3],
            ['Gatka Training Camp for Young Artists', 'Traditional Gatka forms, safety and choreography for stage performance. Open to artists aged 16 to 30.', '620,623', 3, 33, 'Khalsa College Grounds, Amritsar', 28, 3, 50, 1],
            ['Rabindra Sangeet: Voice and Expression', 'Pronunciation, swaralipi reading and expression in Rabindra Sangeet, with sessions by senior exponents.', '76,80', 19, 367, 'Eastern Zonal Cultural Centre, Salt Lake, Kolkata', 33, 4, 30, 2],
            ['Mural Painting: Bhitti Chitra Traditions', 'Hands-on workshop on traditional wall painting: surface preparation, natural colours and composition.', '632,634', 24, 524, 'West Zone Cultural Centre Art Gallery, Ahmedabad', 40, 7, 18, 4],
            ['Odissi Abhinaya Masterclass', 'Expressional dance (abhinaya) in Odissi through Gita Govinda ashtapadis.', '59,61', 21, 414, 'Odisha Sangeet Natak Akademi Hall, Anugul', -30, 3, 25, 2],
            ['Carnatic Instrumental Ensemble', 'Ensemble playing for veena, violin, flute and mridangam artists, ending with a concert.', '71,75', 27, 607, 'Chowdiah Memorial Hall, Bengaluru', -45, 5, 30, 5],
            ['Clay Modelling and Mask Making', 'Traditional clay modelling and mask making for theatre and festival use.', '632,638', 18, 334, 'Srimanta Sankaradeva Kalakshetra Outreach Centre, Barpeta', -60, 4, 20, 7],
        ];

        foreach ($rows as [$title, $desc, $artForms, $state, $district, $venue, $startIn, $days, $seats, $zcc]) {
            if (DB::table('workshops')->where('title', $title)->exists()) {
                continue;
            }
            $starts = $today->copy()->addDays($startIn)->setTime(10, 0);
            DB::table('workshops')->insert([
                'title' => $title, 'description' => $desc, 'art_form_ids' => $artForms,
                'state_id' => $state, 'district_id' => $district, 'venue' => $venue, 'map_url' => null,
                'starts_at' => $starts, 'ends_at' => $starts->copy()->addDays($days - 1)->setTime(17, 0),
                'seats' => $seats, 'contact_person' => 'Programme Officer', 'contact_mobile' => '9876543210',
                'contact_email' => 'workshops@example.com', 'attachment' => null, 'zcc_id' => $zcc,
                'status' => 1, 'created_by' => 1, 'updated_by' => 1, 'created_at' => now(), 'updated_at' => now(),
            ]);
        }
    }
}
