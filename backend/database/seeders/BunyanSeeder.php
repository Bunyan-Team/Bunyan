<?php

namespace Database\Seeders;

use App\Models\Location;
use App\Models\User;
use Illuminate\Database\Seeder;

/**
 * المحافظات والمديريات المطابقة لـ Flutter داخل جدول locations في كل البيئات.
 * حساب مدير تجريبي لبيئتي التطوير المحلي والاختبار.
 */
class BunyanSeeder extends Seeder
{
    /**
     * المدينة (المحافظة) => قائمة المناطق (المديريات) بنفس ترتيب وتسميات Flutter.
     *
     * @var array<string, list<string>>
     */
    private const YEMEN_LOCATIONS = [
        'أمانة العاصمة' => [
            'السبعين', 'معين', 'الوحدة', 'الصافية', 'الثورة',
            'التحرير', 'آزال', 'شعوب', 'صنعاء القديمة', 'بني الحارث',
        ],
        'محافظة صنعاء' => ['سنحان وبني بهلول', 'همدان', 'بني مطر', 'أرحب'],
        'عدن' => ['خور مكسر', 'المنصورة', 'الشيخ عثمان', 'صيرة (كريتر)'],
        'تعز' => ['القاهرة', 'المظفر', 'صالة'],
        'إب' => ['الظهار', 'المشنة', 'جبلة'],
        'حضرموت' => ['مدينة المكلا', 'سيئون', 'تريم'],
    ];

    public function run(): void
    {
        foreach (self::YEMEN_LOCATIONS as $city => $areas) {
            foreach ($areas as $area) {
                Location::firstOrCreate([
                    'country' => 'اليمن',
                    'city' => $city,
                    'area' => $area,
                ]);
            }
        }

        if (!app()->environment(['local', 'testing'])) {
            return;
        }

        User::firstOrCreate(
            ['email' => 'admin@bunyan.ye'],
            [
                'full_name' => 'مدير النظام الرئيسي',
                'password_hash' => 'Admin@12345',
                'phone' => '+967770000001',
                'system_role' => 'admin',
                'account_status' => 'active',
                'email_verified_at' => now(),
            ]
        );
    }
}
