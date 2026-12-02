<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class BunyanSeeder extends Seeder
{
    public function run(): void
    {
        $now = now();

        // 1. Canonical Yemen Locations matching Flutter yemen_locations_repository.dart
        $locations = [
            // أمانة العاصمة (amanat_alasimah) - 10 directorates
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'السبعين', 'area_code' => 'sabain'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'معين', 'area_code' => 'maeen'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'الوحدة', 'area_code' => 'wahdah'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'الصافية', 'area_code' => 'safiyah'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'الثورة', 'area_code' => 'thawrah'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'التحرير', 'area_code' => 'tahrir'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'آزال', 'area_code' => 'azal'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'شعوب', 'area_code' => 'shuub'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'صنعاء القديمة', 'area_code' => 'old_sanaa'],
            ['city' => 'أمانة العاصمة', 'city_code' => 'amanat_alasimah', 'area' => 'بني الحارث', 'area_code' => 'bani_alharith'],
            // محافظة صنعاء (sanaa_gov)
            ['city' => 'محافظة صنعاء', 'city_code' => 'sanaa_gov', 'area' => 'سنحان وبني بهلول', 'area_code' => 'sanhan'],
            ['city' => 'محافظة صنعاء', 'city_code' => 'sanaa_gov', 'area' => 'همدان', 'area_code' => 'hamdan'],
            ['city' => 'محافظة صنعاء', 'city_code' => 'sanaa_gov', 'area' => 'بني مطر', 'area_code' => 'bani_matar'],
            ['city' => 'محافظة صنعاء', 'city_code' => 'sanaa_gov', 'area' => 'أرحب', 'area_code' => 'arhab'],
            // عدن (aden)
            ['city' => 'عدن', 'city_code' => 'aden', 'area' => 'خور مكسر', 'area_code' => 'khormaksar'],
            ['city' => 'عدن', 'city_code' => 'aden', 'area' => 'المنصورة', 'area_code' => 'mansoora'],
            ['city' => 'عدن', 'city_code' => 'aden', 'area' => 'الشيخ عثمان', 'area_code' => 'sheikh_othman'],
            ['city' => 'عدن', 'city_code' => 'aden', 'area' => 'صيرة (كريتر)', 'area_code' => 'crater'],
            // تعز (taiz)
            ['city' => 'تعز', 'city_code' => 'taiz', 'area' => 'القاهرة', 'area_code' => 'qahirah'],
            ['city' => 'تعز', 'city_code' => 'taiz', 'area' => 'المظفر', 'area_code' => 'mudhaffar'],
            ['city' => 'تعز', 'city_code' => 'taiz', 'area' => 'صالة', 'area_code' => 'salah'],
            // إب (ibb)
            ['city' => 'إب', 'city_code' => 'ibb', 'area' => 'الظهار', 'area_code' => 'dhihar'],
            ['city' => 'إب', 'city_code' => 'ibb', 'area' => 'المشنة', 'area_code' => 'mashannah'],
            ['city' => 'إب', 'city_code' => 'ibb', 'area' => 'جبلة', 'area_code' => 'jiblah'],
            // حضرموت (hadhramaut)
            ['city' => 'حضرموت', 'city_code' => 'hadhramaut', 'area' => 'المكلا', 'area_code' => 'mukalla'],
            ['city' => 'حضرموت', 'city_code' => 'hadhramaut', 'area' => 'سيئون', 'area_code' => 'seiyun'],
            ['city' => 'حضرموت', 'city_code' => 'hadhramaut', 'area' => 'تريم', 'area_code' => 'tarim'],
        ];

        foreach ($locations as $loc) {
            DB::table('locations')->updateOrInsert(
                ['city_code' => $loc['city_code'], 'area_code' => $loc['area_code']],
                [
                    'country' => 'اليمن',
                    'city' => $loc['city'],
                    'area' => $loc['area'],
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
        }

        // 2. Default Admin Account (Eng. Mohammed Ismail)
        DB::table('users')->updateOrInsert(
            ['email' => 'eng.m.alsayed.it@gmail.com'],
            [
                'name' => 'محمد إسماعيل',
                'phone' => '+967770000001',
                'password' => Hash::make('BunyanAdmin@2026'),
                'role' => 'admin',
                'account_status' => 'active',
                'terms_accepted' => true,
                'email_verified_at' => $now,
                'created_at' => $now,
                'updated_at' => $now,
            ]
        );
    }
}
