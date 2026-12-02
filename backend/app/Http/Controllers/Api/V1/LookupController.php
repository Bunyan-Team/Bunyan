<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class LookupController extends Controller
{
    public function locations(): JsonResponse
    {
        $rows = DB::table('locations')->orderBy('id')->get();
        $grouped = [];

        foreach ($rows as $row) {
            if (!isset($grouped[$row->city_code])) {
                $grouped[$row->city_code] = [
                    'id' => $row->city_code,
                    'name' => $row->city,
                    'directorates' => [],
                ];
            }
            $grouped[$row->city_code]['directorates'][] = [
                'id' => $row->area_code,
                'location_id' => $row->id,
                'name' => $row->area,
            ];
        }

        return response()->json([
            'data' => array_values($grouped),
        ]);
    }

    public function categories(): JsonResponse
    {
        return response()->json([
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
        ]);
    }
}
