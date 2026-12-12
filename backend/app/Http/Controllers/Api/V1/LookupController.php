<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Location;
use Illuminate\Http\JsonResponse;

class LookupController extends Controller
{
    /**
     * المواقع مجمّعة حسب المدينة (المحافظة) من جدول locations (المفتاح location_id).
     */
    public function locations(): JsonResponse
    {
        $grouped = Location::query()
            ->orderBy('location_id')
            ->get()
            ->groupBy('city')
            ->map(fn ($areas, $city) => [
                'country' => $areas->first()->country,
                'city' => $city,
                'areas' => $areas->map(fn (Location $location) => [
                    'location_id' => $location->location_id,
                    'area' => $location->area,
                ])->values(),
            ])
            ->values();

        return response()->json([
            'success' => true,
            'message' => 'تم جلب المواقع بنجاح.',
            'data' => $grouped,
            'meta' => null,
        ]);
    }

    public function categories(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => 'تم جلب الفئات بنجاح.',
            'data' => [
                [
                    'id' => 'engineering',
                    'title' => 'هندسة ومكاتب هندسية',
                    'services' => [
                        'تصميم مخططات معمارية وإنشائية',
                        'إشراف هندسي ميداني على التنفيذ',
                        'فحص وتقييم هندسي لمبنى قائم',
                        'حصر كميات ومواصفات فنية',
                    ],
                ],
                [
                    'id' => 'contracting',
                    'title' => 'مقاولات وشركات',
                    'services' => [
                        'بناء عظم أو تسليم مفتاح',
                        'ترميم وتوسعة مبنى سكني',
                        'إصلاح تسربات الأسطح والعزل المائي',
                        'تشطيبات متكاملة للواجهات والداخل',
                    ],
                ],
                [
                    'id' => 'craftsmen',
                    'title' => 'حرفيون',
                    'services' => [
                        'تأسيس وصيانة الكهرباء المنزلية',
                        'أعمال السباكة والتمديدات الصحية',
                        'اللياسة والبلاط والسيراميك',
                        'الدهانات والديكورات الجبسية والنجارة',
                    ],
                ],
                [
                    'id' => 'materials',
                    'title' => 'توريد مواد',
                    'services' => [
                        'توريد حديد تسليح وإسمنت وخرسانة',
                        'توريد أحجار بناء وبلك وياجور',
                        'توريد مواد سباكة وكهرباء وإنارة',
                        'توريد بلاط ورخام وأخشاب بناء',
                    ],
                ],
            ],
            'meta' => null,
        ]);
    }
}
