<?php

namespace Database\Seeders;

use App\Models\AdministrativeRecord;
use App\Models\Location;
use App\Models\Owner;
use App\Models\ServiceProvider;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class CoreGovernanceTestSeeder extends Seeder
{
    public function run(): void
    {
        // 1. موقع جغرافي من البيانات التأسيسية (BunyanSeeder) بنفس تسميات Flutter
        $location = Location::firstOrCreate(
            ['country' => 'اليمن', 'city' => 'أمانة العاصمة', 'area' => 'السبعين']
        );

        // 2. إنشاء مدير نظام نشط
        $admin = User::firstOrCreate(
            ['email' => 'admin@bunyan.ye'],
            [
                'full_name' => 'مدير النظام الرئيسي',
                'password_hash' => Hash::make('Admin@12345'),
                'phone' => '+967770000001',
                'system_role' => 'admin',
                'account_status' => 'active',
            ]
        );

        // 3. إنشاء صاحب مشروع بحالة انتظار ثم اعتماده من المدير
        $ownerUser = User::firstOrCreate(
            ['email' => 'owner@bunyan.ye'],
            [
                'full_name' => 'أحمد علي - مالك مشروع',
                'password_hash' => Hash::make('Owner@12345'),
                'phone' => '+967770000002',
                'system_role' => 'owner',
                'account_status' => 'pending_approval',
            ]
        );

        if ($ownerUser->account_status !== 'active') {
            $ownerUser->update([
                'account_status' => 'active',
                'approved_by' => $admin->user_id,
            ]);

            AdministrativeRecord::create([
                'admin_user_id' => $admin->user_id,
                'record_type' => 'user_approval',
                'related_entity_type' => 'user',
                'related_entity_id' => $ownerUser->user_id,
                'notes' => 'تم التحقق من الهوية واعتماد حساب صاحب المشروع.',
            ]);
        }

        Owner::firstOrCreate(
            ['user_id' => $ownerUser->user_id],
            [
                'location_id' => $location->location_id,
                'owner_type' => 'residential',
                'identity_number' => 'ID-100200300',
            ]
        );

        // 4. إنشاء مقدم خدمة نشط وملفه المهني
        $providerUser = User::firstOrCreate(
            ['email' => 'provider@bunyan.ye'],
            [
                'full_name' => 'مكتب الإعمار الهندسي',
                'password_hash' => Hash::make('Provider@12345'),
                'phone' => '+967770000003',
                'system_role' => 'provider',
                'account_status' => 'active',
                'approved_by' => $admin->user_id,
            ]
        );

        ServiceProvider::firstOrCreate(
            ['user_id' => $providerUser->user_id],
            [
                'location_id' => $location->location_id,
                'provider_type' => 'engineering_office',
                'specialization' => 'التصميم المعماري والإشراف الإنشائي',
                'license_number' => 'ENG-2026-9988',
                'experience_years' => 8,
            ]
        );
    }
}
