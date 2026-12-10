<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Art Form / Sub Art Form master from "Opportunity_Hub_Art_Form_and_Sub_Art_Form.pdf" (Dec 2026).
 *
 * Existing art forms keep their ids (artists keep their selection); three are renamed to the
 * list's names. Sub art forms already present (same name, case-insensitive) are not added
 * again; ones not in the list stay as they are.
 */
return new class extends Migration
{
    private const INDIA = 104;

    /** List name => existing art form name it replaces. */
    private const RENAME = [
        'Classical & Traditional Dance'        => 'Classical & Traditional Dance Form',
        'Modern / Contemporary Dance'          => 'Modern Experimental/Contemporary Dance',
        'Semi-Classical, Light & Modern Music' => 'Semi-classical, Light, Modern Music',
    ];

    /** Spelling variants of the same sub art form: existing name => list name. */
    private const SUB_RENAME = [
        'Bharatnatyam' => 'Bharatanatyam',
        'Qawali'       => 'Qawwali',
    ];

    public function up(): void
    {
        $now = now();
        DB::transaction(function () use ($now) {
            $nextId = (int) DB::table('art_forms')->max('id') + 1;
            $position = 0;

            foreach ($this->list() as $artForm => $subs) {
                $position++;
                $oldName = self::RENAME[$artForm] ?? $artForm;
                $parentId = DB::table('art_forms')->where('parent_id', 0)
                    ->whereRaw('LOWER(name) IN (?, ?)', [mb_strtolower($oldName), mb_strtolower($artForm)])->value('id');
                if ($parentId) {
                    DB::table('art_forms')->where('id', $parentId)->update(['name' => $artForm, 'sort_order' => $position, 'updated_at' => $now]);
                } else {
                    $parentId = $nextId++;
                    DB::table('art_forms')->insert([
                        'id' => $parentId, 'parent_id' => 0, 'country_id' => self::INDIA, 'name' => $artForm,
                        'status' => 1, 'sort_order' => $position, 'created_at' => $now, 'updated_at' => $now,
                    ]);
                }

                foreach (self::SUB_RENAME as $from => $to) {
                    if (in_array($to, $subs, true)) {
                        DB::table('art_forms')->where('parent_id', $parentId)->whereRaw('LOWER(name) = ?', [mb_strtolower($from)])
                            ->update(['name' => $to, 'updated_at' => $now]);
                    }
                }
                $existing = DB::table('art_forms')->where('parent_id', $parentId)->pluck('id', 'name')
                    ->mapWithKeys(fn ($id, $name) => [mb_strtolower(trim($name)) => $id]);

                foreach (array_values($subs) as $i => $sub) {
                    $id = $existing[mb_strtolower($sub)] ?? null;
                    if ($id) {
                        DB::table('art_forms')->where('id', $id)->update(['sort_order' => $i + 1, 'updated_at' => $now]);
                        continue;
                    }
                    DB::table('art_forms')->insert([
                        'id' => $nextId++, 'parent_id' => $parentId, 'country_id' => self::INDIA, 'name' => $sub,
                        'status' => 1, 'sort_order' => $i + 1, 'created_at' => $now, 'updated_at' => $now,
                    ]);
                    $existing[mb_strtolower($sub)] = true;
                }
            }
        });
    }

    public function down(): void
    {
        // Data import: artists may already use the added art forms, so nothing is removed.
    }

    /** @return array<string, string[]> art form => sub art forms, as in the list. */
    private function list(): array
    {
        $out = [];
        foreach (preg_split('/\R/', trim(self::DATA)) as $line) {
            [$artForm, $sub] = array_map(fn ($s) => trim($s, " \t,"), explode('|', $line, 2));
            if ($artForm !== '' && $sub !== '') {
                $out[$artForm][] = $sub;
            }
        }

        return $out;
    }

    private const DATA = <<<'TXT'
Classical & Traditional Dance|Bharatanatyam
Classical & Traditional Dance|Chhau
Classical & Traditional Dance|Gotipua
Classical & Traditional Dance|Goudiya Nritya
Classical & Traditional Dance|Kathak
Classical & Traditional Dance|Kathakali
Classical & Traditional Dance|Kharswan Chhau
Classical & Traditional Dance|Kittiyattam
Classical & Traditional Dance|Kuchipudi
Classical & Traditional Dance|Mahari
Classical & Traditional Dance|Manbhum Chhau
Classical & Traditional Dance|Manipuri
Classical & Traditional Dance|Manthrankam & Nangiarkoothu
Classical & Traditional Dance|Mayurbhanj Chhau
Classical & Traditional Dance|Mohiniyattam
Classical & Traditional Dance|Odissi
Classical & Traditional Dance|Ottan Thullal
Classical & Traditional Dance|Purulia Chhau
Classical & Traditional Dance|Sattriya
Classical & Traditional Dance|Seraikella Chhau
Classical Music|Carnatic Vocal
Classical Music|Classical Music
Classical Music|Classical Vocal
Classical Music|Dhurpad vocal
Classical Music|Flute
Classical Music|Jal Tarang
Classical Music|Mirudhangam concert
Classical Music|Sarod Vadan
Classical Music|Satriya Sangit
Classical Music|Sitar Vadan
Classical Music|Tabla Vadan
Classical Music|Tala Vag Kachehri
Classical Music|Veena Recital
Classical Music|Violin Recital
Folk Art|Aalah Gayan
Folk Art|Aalha Gayan
Folk Art|Adiwasi Gair Dance
Folk Art|Alkup Gaan
Folk Art|Angi Ger
Folk Art|Animal Mask Dance
Folk Art|Ashtijam Gayan
Folk Art|Awadh Nritya
Folk Art|Awadhi Folk Dance
Folk Art|Awadhi Lokgeet
Folk Art|Badai Nritya
Folk Art|Badhai
Folk Art|Badhai / Norta Dance
Folk Art|Bagarumba
Folk Art|Baghali Geet
Folk Art|Bagheli Gayan
Folk Art|Bahrupiya
Folk Art|Baiga Karma (M.P)
Folk Art|BAJASHAL (ODISHA)
Folk Art|Balti
Folk Art|Bamrasiya
Folk Art|Banch Nagma
Folk Art|Band and Bommai
Folk Art|Banjara Nritya
Folk Art|Bansuri Vadan
Folk Art|Bardoi shikala
Folk Art|Baredi Dance
Folk Art|Baredi Nritya
Folk Art|Bathukamma
Folk Art|Bazigar
Folk Art|Beda Rass
Folk Art|Been Vadan
Folk Art|Been-Jogi
Folk Art|Beesu Kamsale
Folk Art|Bengal Folk dance
Folk Art|Bengali Folk
Folk Art|Bhag & Ghoomer
Folk Art|Bhand Pather – Folk Theatre
Folk Art|Bhandiya
Folk Art|Bhangra
Folk Art|Bhangra & Gidha
Folk Art|Bhangra, Jindua
Folk Art|Bhapang Vadan
Folk Art|Bharalta Nritya
Folk Art|Bharat Milap Bundeli Ramayan
Folk Art|Bharatalila
Folk Art|Bharud Dance
Folk Art|Bharudh
Folk Art|Bhavai
Folk Art|Bhavai Dance
Folk Art|Bhojpuri
Folk Art|Bhojpuri Lokgeet
Folk Art|Bhovada Mask Dance
Folk Art|Bhutiya Janjatiya Lok Nritya
Folk Art|Bihar ki Loknritya
Folk Art|Bihu
Folk Art|Birha
Folk Art|Bommai
Folk Art|Bommalattam
Folk Art|Bonalu
Folk Art|Bonalu Dance
Folk Art|Bordhulia
Folk Art|Boro/ Dausari Delai
Folk Art|Bou Nach (WEST BENGAL)
Folk Art|Budiyat
Folk Art|Bundeli Folk Drama
Folk Art|Bundelkhandi Lokgayan
Folk Art|Buttabommulu and Puliveshalu
Folk Art|Chadheya
Folk Art|Chadheya Nata
Folk Art|Chaiti Utsav Dance
Folk Art|Chakhesang Chele Pheta
Folk Art|Chakrati Nritya
Folk Art|Chakri
Folk Art|Chakri Dance
Folk Art|Chang Dhamal
Folk Art|Changai Nritya
Folk Art|Chapeli Dance
Folk Art|Chapeli Nritya
Folk Art|Chari & Ghoomar Dance
Folk Art|Chari Dance
Folk Art|Chari, Bhawai
Folk Art|Chari/ Mangniyar
Folk Art|Charkula/ Barsane ki Holi
Folk Art|Chau & Paika Nritya
Folk Art|Chelipili Combe
Folk Art|Chenda Melam
Folk Art|Cheraw
Folk Art|Cheti Gayan
Folk Art|Chhapeli, Ghasiari, Thadia Choufla
Folk Art|Chhatisgarh Ke Loknritya
Folk Art|Chindu Yakshgan
Folk Art|Cholar Nritya
Folk Art|Choliya Nritya
Folk Art|Cholom Jagoi Nritya
Folk Art|Chrew Nritya
Folk Art|Classical Instrument & Dance
Folk Art|Daang Dance
Folk Art|Dalkhai dance
Folk Art|Danda Nacha
Folk Art|Dandiya Dance
Folk Art|Dandiya Raas
Folk Art|Dangali Dhola Dance
Folk Art|Dangari Gaja (M.S)
Folk Art|Dangi Dance
Folk Art|Dappu
Folk Art|Dappu (Ladies)
Folk Art|Dayra Gayan
Folk Art|Dedhiya Purvi Nritya
Folk Art|Dediya
Folk Art|Dediya Dance
Folk Art|Dekhani Dance
Folk Art|Deosri Delai
Folk Art|Deru Dance
Folk Art|Desert Symphony
Folk Art|Devarattam
Folk Art|Devi Nritya
Folk Art|Dhadhi Gayan
Folk Art|Dhakki Badya
Folk Art|Dhamal
Folk Art|Dhamali / Dhambali
Folk Art|Dhangda Dhangidi Dance
Folk Art|Dharkari Nritya
Folk Art|Dhemsa
Folk Art|Dhimeryai Loknritya
Folk Art|Dhobiya Nritya
Folk Art|Dhol Tasha
Folk Art|Dhumpa
Folk Art|Dimsa
Folk Art|Diwari
Folk Art|Dogri , Kud
Folk Art|Dogri Dance
Folk Art|Dogri Singing
Folk Art|Dogri, Jagrana, Pahadi Dance
Folk Art|Dollu Kunitha
Folk Art|Dollu Kunitha / Veeragasi
Folk Art|Domkach Nritya
Folk Art|Dummy Horse Dance
Folk Art|Dummy Horse, Karagam, Kavadi, Oyilattam and Nyandimelam
Folk Art|Durha
Folk Art|Fag & Jhumar Dance
Folk Art|Farwahi Nritya
Folk Art|Folk Band
Folk Art|Folk Dance
Folk Art|Folk Dance and songs
Folk Art|Folk Instrumental
Folk Art|Folk Orchestra of Punjab
Folk Art|Folk Singing of Uttarakhand
Folk Art|Folk Theatre – Bhagat, Bhantra
Folk Art|Folk Theatre – Naqal
Folk Art|Gaddi Natti
Folk Art|Gair Vadan
Folk Art|Gangor Nritya
Folk Art|Gangoue Nritya
Folk Art|Garade Gombe
Folk Art|Garagalu
Folk Art|Garba & Dandiya Nritya
Folk Art|Garba Dandiya Raas
Folk Art|Garba Nritya
Folk Art|Gargalu / Veernatyam
Folk Art|Garhwali Dance
Folk Art|Gatha Gayan
Folk Art|Gavri Dance
Folk Art|Gedi Dance
Folk Art|Gedi Dance / Kaksar Dance
Folk Art|Geetru
Folk Art|Ger Dance
Folk Art|Ghanta Mrudanga Badya
Folk Art|Ghanta Murdanga
Folk Art|Ghat, Pooja Nritya
Folk Art|Ghoda Nacha
Folk Art|Ghode Modni Dance
Folk Art|Ghoomar & Bhawai Nritya
Folk Art|Ghoomar Dance
Folk Art|Ghoomar Haryana Dance
Folk Art|Ghoomar, Chakri Nritya
Folk Art|Ghoomar, Phag
Folk Art|Ghoomar- Bhavai
Folk Art|Ghubkudu
Folk Art|Ghumat Vadan
Folk Art|Ghumura Dance
Folk Art|Giddha
Folk Art|Gojri Nritya
Folk Art|Gondhal Dance
Folk Art|Goragara Kunitha
Folk Art|Goria
Folk Art|Gour Madiya,
Folk Art|Guduka
Folk Art|Gudum Baja
Folk Art|Gudumbaaja Nritya
Folk Art|Gurumulu Dance
Folk Art|Gussadi
Folk Art|Guwalini Dance (Kush Rasbonshi Tribe)
Folk Art|Halu Vesha
Folk Art|Harikadhai
Folk Art|Harul Nritya
Folk Art|Haryanavi Folk Singing
Folk Art|Haryanavi Folk Theatre – Swang
Folk Art|Himachal Ke Loknritya
Folk Art|Himachali Giddha
Folk Art|Himachali Lok Gayan
Folk Art|Hojagiri
Folk Art|Holi Nritya
Folk Art|Irai Nadanam
Folk Art|Islamic Kolkali
Folk Art|J&K Ke Loknritya
Folk Art|Jabro, Flower, Sandol
Folk Art|Jaghrana
Folk Art|Jagran, Jogwa
Folk Art|Jangam-Jogi
Folk Art|Jaunsari & Tandi
Folk Art|Jaunsari, Harul Nritya
Folk Art|Jhamakra
Folk Art|Jharkhand Ke Loknritya
Folk Art|Jhijhia Nritya
Folk Art|Jhoomar
Folk Art|Jhumar
Folk Art|Jikkattam
Folk Art|Jimbalamelam
Folk Art|Jjat Jatin
Folk Art|Jodi Sankha
Folk Art|Jogathi Niruthya
Folk Art|Juja Jaja
Folk Art|Kaaliyatam
Folk Art|Kabir Gayan
Folk Art|Kachhi Ghodi
Folk Art|Kajari Gayan
Folk Art|Kajri Dance
Folk Art|Kajri Gayan
Folk Art|Kalbelia
Folk Art|Kalbelia, Langa/Mangniar Singing
Folk Art|Kalibai (Rajasthan)
Folk Art|Kaliyattam
Folk Art|Kamar Nritya
Folk Art|Kangda Nritya
Folk Art|Kangeelu Kunitha
Folk Art|Kaniyan Koothu
Folk Art|Karagam, Kavadi, Dummy Horse and Oyilattam
Folk Art|Karanataka Gondholu
Folk Art|Karma Nritya
Folk Art|Karsa Dance
Folk Art|Kashad Mastieh
Folk Art|Kashad –Masti
Folk Art|Kashmiri Pandit Nritya
Folk Art|Kathi
Folk Art|Kathputali
Folk Art|Kattaikalattam/ Oyilattam
Folk Art|Kavadi, Pambai
Folk Art|Keharwa Nritya
Folk Art|Kerala Natyam
Folk Art|Kerela Ke Loknritya
Folk Art|Khodia Nritya
Folk Art|Kinnauri Natti
Folk Art|Kinnauri Veena Vadan
Folk Art|Kodagu Folk Dance
Folk Art|Kolattam Dance
Folk Art|Koli Dance
Folk Art|Kolkali
Folk Art|Kombu Koya
Folk Art|Kombu Vadhyam
Folk Art|Kommu Koya Dance
Folk Art|Kuchamani Khayal
Folk Art|Kud
Folk Art|Kui Dance
Folk Art|Kumauni Loknritya
Folk Art|Kummati Kali
Folk Art|Kummi & Kollattam
Folk Art|Kushan Gaan
Folk Art|Lai Haraoba
Folk Art|Lakhey Mask
Folk Art|Lal Angi Gair Dance
Folk Art|Lambadi Dance
Folk Art|Lambani
Folk Art|Langa Gayan
Folk Art|Langa Manganihar Gayan
Folk Art|Langkhun Dance (Tewa Tribe)
Folk Art|Lanjia Soura Dance
Folk Art|Launda Naach
Folk Art|Lavani Dance
Folk Art|Lawa Tana Dance (Hazong Tribe)
Folk Art|Lebang Bumani Dance
Folk Art|Lezim
Folk Art|Lingo Nritya
Folk Art|Lok Gatha Gayan
Folk Art|Lok Gayan
Folk Art|Lok Nritya
Folk Art|Lok Nritya of Maharashtra (Transgender)
Folk Art|Loor Nritya
Folk Art|Luddi
Folk Art|Maadu Mayil
Folk Art|Madhuri / Dhimsa
Folk Art|Madhya Pradesh Ke Loknritya
Folk Art|Magala Isai
Folk Art|Magniyar Gayan
Folk Art|Magniyar Symphony
Folk Art|Maharashtra Ke Loknritya
Folk Art|Mahilla Veeragasi
Folk Art|Mahusu Nati
Folk Art|Maithali Gaan
Folk Art|Malwai Giddha
Folk Art|Mamita Dance
Folk Art|Mand Gayan
Folk Art|Manganiyar
Folk Art|Manipur Ke Loknritya
Folk Art|Mappila Kolkkali
Folk Art|Marakkal Attam
Folk Art|Mardana Jhumair
Folk Art|Mardani Jumar
Folk Art|Marfa Dance
Folk Art|Margamkali
Folk Art|Maruni Dance
Folk Art|Mashak Vadan
Folk Art|Mata Nanda Devi Jatra
Folk Art|Mathuri &Dhimsa
Folk Art|Mathuri Dance
Folk Art|Matki / Panihari
Folk Art|Mayur Charkula
Folk Art|Mayur Dance
Folk Art|Meria Dance
Folk Art|Mewasi Dance
Folk Art|Mewasi Dance / Rathwa
Folk Art|Mukho Naach
Folk Art|Mundari Jhumar
Folk Art|Mundari nritya
Folk Art|Naal Vadan
Folk Art|Nachar
Folk Art|Nad Wadan
Folk Art|Naga War Dance
Folk Art|Nagada Vadan
Folk Art|Nagaland Ke Loknritya
Folk Art|Nagari
Folk Art|Nagpuri Nritya
Folk Art|Nandhikole
Folk Art|Nashik Dhol
Folk Art|Natua Dance
Folk Art|Natwa Loknritya
Folk Art|Nautanki
Folk Art|Nimari Gayan
Folk Art|Nivari And Maruni Nritya
Folk Art|North- East Band
Folk Art|Nzanta
Folk Art|Oggu Dholu
Folk Art|Orang Nritya
Folk Art|Oyilattam, Thappattam, Kummi, Kolattam
Folk Art|Pad Dangal
Folk Art|Paidanda
Folk Art|Paika
Folk Art|Pala
Folk Art|Pamabai and Sivan Parvati Vesham
Folk Art|Pandawa Nritya
Folk Art|Pandwani Gayan
Folk Art|Panthi,
Folk Art|Paraiyattam / Thappattam
Folk Art|Parijakali
Folk Art|Pawari Dance
Folk Art|Periyamelam
Folk Art|Phaag
Folk Art|Pong Cholam & Dhol cholam Laiharoba
Folk Art|Pooja Kunita
Folk Art|Powada Dance
Folk Art|Powada Gayan
Folk Art|Prahalad Natak
Folk Art|Prahallada Nataka
Folk Art|Prayag Dhol Vrand Vadan
Folk Art|Puliattam
Folk Art|Pung Cholam
Folk Art|Puppetry
Folk Art|Raas Garaba Nritya
Folk Art|Radha Prema Lila
Folk Art|Radha Premlila
Folk Art|Ragini
Folk Art|Ragni Folk Singing
Folk Art|Rai Nritya
Folk Art|Rai Sayra Nritya
Folk Art|Raibenshe
Folk Art|Rajasthan ka Garasiya Gair Nritya
Folk Art|Rajasthani Lok Geet
Folk Art|Rajasthani Lokgeet
Folk Art|Ramayan Prasang Gayan
Folk Art|Ramleela
Folk Art|Ranapa
Folk Art|Rasleela
Folk Art|Rathwa
Folk Art|Rathwa Dance
Folk Art|Ravan Hattha
Folk Art|Reena Shaila Nritya
Folk Art|Rikhampada
Folk Art|Rikhiya Gayan
Folk Art|Rouf Dance
Folk Art|Saang
Folk Art|Saatakuchi Attam
Folk Art|Safed Aangi Gair
Folk Art|Saharia Swang
Folk Art|Sahariya Swang
Folk Art|Sahi Yatra
Folk Art|Saila Karma
Folk Art|Sama chakewa
Folk Art|Samai Dance
Folk Art|Sambalpuri Dance
Folk Art|Sammi
Folk Art|Sangrai Mog
Folk Art|Sangrain
Folk Art|Sannai Melam
Folk Art|Sanskar Geet
Folk Art|Santhali dance
Folk Art|Sarangi Vadan
Folk Art|Sarlamki
Folk Art|Sehariya Swang
Folk Art|Sevaiyattam
Folk Art|Shank Vadan/ Rannappa
Folk Art|Shankh Vadan
Folk Art|Shariya Swang
Folk Art|Shikari Dance
Folk Art|Shiv Stuti, Panihari
Folk Art|Shivan Parvathy Dance
Folk Art|Shreekhol Badan
Folk Art|Siddhi Dhamal
Folk Art|Sidi Goma Nritya
Folk Art|Sidi Guma Dance
Folk Art|Singari Melam
Folk Art|Singi Chham
Folk Art|Sirmouri Nati
Folk Art|Solaki Nritya
Folk Art|Songi Mukhawate
Folk Art|Stick Walker
Folk Art|Stick Walker, Puppet
Folk Art|Suminagavar Nritya
Folk Art|Sundari Vadan
Folk Art|Talvar Raas
Folk Art|Talwar Rass Dance
Folk Art|Tamang Selo
Folk Art|Tamil Folk Songs
Folk Art|Tappeta gollu
Folk Art|Tarpa Dance
Folk Art|Telangana Lok Nritya
Folk Art|Terahtali & Bhawai Nritya
Folk Art|Terahtali Dance
Folk Art|Thayyam
Folk Art|Theog Nati
Folk Art|Thepatta Gollu
Folk Art|Therukoothu
Folk Art|Theyyam, Thira, Mayooranritham and Chendamelam
Folk Art|Thiruvathiraikali / Oppana
Folk Art|Tholpaavaikoothu
Folk Art|Tholu Bommalata
Folk Art|Thudumbattam
Folk Art|Tiger Dance
Folk Art|Tribal Dance
Folk Art|Tripura Ke Loknritya
Folk Art|Tura Kalangi
Folk Art|Tutari Vadan
Folk Art|Uttar Pradesh Lok Nritya
Folk Art|Vadan
Folk Art|Valli Kummi
Folk Art|Vasawa Dance
Folk Art|Veeragaase
Folk Art|Veernatyam (A.P)
Folk Art|Villupaatu
Folk Art|Waghya Murali
Folk Art|Wangala
Folk Art|Yakshagana
Literature & Recitation|Kamba Ramayanam Recital
Literature & Recitation|Kavya Path
Literature & Recitation|Mantraocharan
Literature & Recitation|Mushayra (M.P, M.S, Guj.)
Literature & Recitation|Panchanga Sravanam
Literature & Recitation|Sahityakar
Literature & Recitation|Swastivachan
Modern / Contemporary Dance|Contemporary
Modern / Contemporary Dance|Creative dance
Semi-Classical, Light & Modern Music|Bhajan
Semi-Classical, Light & Modern Music|Chirutala Bhajana
Semi-Classical, Light & Modern Music|Classical Vocal & Bhakti Sangeet
Semi-Classical, Light & Modern Music|Devaram
Semi-Classical, Light & Modern Music|Devotional songs
Semi-Classical, Light & Modern Music|Dhivyaprabhandam
Semi-Classical, Light & Modern Music|Fusion
Semi-Classical, Light & Modern Music|Fusion Song of Rajasthan
Semi-Classical, Light & Modern Music|Ganesh Vandana
Semi-Classical, Light & Modern Music|Ghazal
Semi-Classical, Light & Modern Music|Gurbani
Semi-Classical, Light & Modern Music|Kabir/ Nirgun Bhajan
Semi-Classical, Light & Modern Music|Kachhi Bhajan
Semi-Classical, Light & Modern Music|Kashmiri Sufi & Folk Music
Semi-Classical, Light & Modern Music|Laya Madhuraa (Divine Ensemble)
Semi-Classical, Light & Modern Music|Lok Sangeet & Bhajan
Semi-Classical, Light & Modern Music|Natyageet
Semi-Classical, Light & Modern Music|Nazrul Geeti
Semi-Classical, Light & Modern Music|Punjabi Folk/ Sufi Singing
Semi-Classical, Light & Modern Music|Qawwali
Semi-Classical, Light & Modern Music|Rabindra Sangeet
Semi-Classical, Light & Modern Music|Semi-Classical Vocal
Semi-Classical, Light & Modern Music|Sufi Gayan
Semi-Classical, Light & Modern Music|Sugam Sangeet
Theatre|Amrapali Dance Drama
Theatre|Chakrvihu Drama
Theatre|Dance Drama
Theatre|Demonstration of Surabhi Natakam
Theatre|He Bandh Reshmache Drama
Theatre|Historical Drama
Theatre|Mythological Drama
Theatre|Nritya Natika
Theatre|Nukkad Natak
Theatre|Pavalakodi Drama
Theatre|Tamil Drama
Theatre|Tathagat Drama / Tharigatha
Theatre|Theatre
Traditional Martial & Physical Arts|Bundelkhandi Marshal Arts
Traditional Martial & Physical Arts|Dan Patta & Mardani Khel
Traditional Martial & Physical Arts|Gatka
Traditional Martial & Physical Arts|Kai Silambam
Traditional Martial & Physical Arts|Kalaripayattu
Traditional Martial & Physical Arts|Malkhamb
Traditional Martial & Physical Arts|Paika Akada (Odisha)
Traditional Martial & Physical Arts|Silambattam
Traditional Martial & Physical Arts|Thangta Cheral Jagoi
Traditional Martial & Physical Arts|Thangta Group (Manipur)
Traditional Martial & Physical Arts|Yoga
Visual Arts, Crafts & Handloom|Bamboo Craft
Visual Arts, Crafts & Handloom|Bhitti Chitra Painting (Mural Art)
Visual Arts, Crafts & Handloom|Cherial Mask Making
Visual Arts, Crafts & Handloom|Cheriyal Mask
Visual Arts, Crafts & Handloom|Chitrakala
Visual Arts, Crafts & Handloom|Clay Molding, sculpture & Mask
Visual Arts, Crafts & Handloom|Craft (Bihar)
Visual Arts, Crafts & Handloom|Craft (Tripura)
Visual Arts, Crafts & Handloom|Dokra crafts
Visual Arts, Crafts & Handloom|Dry Flowers
Visual Arts, Crafts & Handloom|Embroidered & Crochet
Visual Arts, Crafts & Handloom|Gond Painting
Visual Arts, Crafts & Handloom|Handloom
Visual Arts, Crafts & Handloom|Jhabua Dolls Making
Visual Arts, Crafts & Handloom|Kasth Shilp
Visual Arts, Crafts & Handloom|Kila Making
Visual Arts, Crafts & Handloom|Loha Shilp
Visual Arts, Crafts & Handloom|Mandna painting
Visual Arts, Crafts & Handloom|Mitti Shilp
Visual Arts, Crafts & Handloom|Murtikala
Visual Arts, Crafts & Handloom|Painting
Visual Arts, Crafts & Handloom|Paitkar Painting
Visual Arts, Crafts & Handloom|Photography
Visual Arts, Crafts & Handloom|Rangoli
Visual Arts, Crafts & Handloom|Terracotta
Visual Arts, Crafts & Handloom|Terracotta Craft & Clay Modelling
Visual Arts, Crafts & Handloom|Traditional Mask
Visual Arts, Crafts & Handloom|Tribal Craft
Visual Arts, Crafts & Handloom|Tribal Huts Making
Visual Arts, Crafts & Handloom|Warli Painting
Visual Arts, Crafts & Handloom|Woollen Clothes
TXT;
};
