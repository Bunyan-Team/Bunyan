<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // المواقع في كل البيئات، والمدير التجريبي في بيئتي التطوير والاختبار.
        $this->call(BunyanSeeder::class);

        // حسابات تجريبية (مالك + مقدم خدمة + سجل اعتماد) لبيئات التطوير والاختبار فقط
        if (app()->environment(['local', 'testing'])) {
            $this->call(CoreGovernanceTestSeeder::class);
        }
    }
}
