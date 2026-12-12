<?php

namespace Tests\Feature;

use App\Models\AdministrativeRecord;
use App\Models\Location;
use App\Models\Owner;
use App\Models\ServiceProvider;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

/**
 * يتحقق أن هجرات Laravel تبني مخطط الحوكمة كاملاً (القيود + الـ Triggers الخمسة)
 * وأن البيانات التأسيسية متوافقة معه.
 */
class CoreGovernanceSchemaTest extends TestCase
{
    use RefreshDatabase;

    protected bool $seed = true;

    public function test_seeders_create_flutter_locations_admin_and_demo_profiles(): void
    {
        $this->assertSame(27, Location::count());
        $this->assertTrue(User::where('email', 'admin@bunyan.ye')->first()->isAdmin());
        $this->assertSame(1, Owner::count());
        $this->assertSame(1, ServiceProvider::count());
        $this->assertSame(1, AdministrativeRecord::count());
    }

    public function test_password_hash_column_works_with_laravel_auth(): void
    {
        $admin = User::where('email', 'admin@bunyan.ye')->first();

        $this->assertTrue(Hash::check('Admin@12345', $admin->getAuthPassword()));
        $this->assertSame('password_hash', $admin->getAuthPasswordName());
    }

    public function test_user_trigger_normalizes_email_and_sets_approved_at(): void
    {
        $user = User::create([
            'full_name' => '  مستخدم جديد  ',
            'email' => 'NEW.User@Bunyan.YE',
            'password_hash' => 'Secret@123',
            'phone' => '771234567',
            'system_role' => 'owner',
            'account_status' => 'active',
        ])->fresh();

        $this->assertSame('new.user@bunyan.ye', $user->email);
        $this->assertSame('مستخدم جديد', $user->full_name);
        $this->assertNotNull($user->approved_at);
    }

    public function test_google_user_without_password_is_allowed_but_no_auth_method_is_rejected(): void
    {
        User::create([
            'full_name' => 'مستخدم جوجل',
            'email' => 'google@bunyan.ye',
            'google_id' => 'google-sub-123',
            'phone' => '772222222',
            'system_role' => 'owner',
        ]);
        $this->assertDatabaseHas('users', ['email' => 'google@bunyan.ye', 'password_hash' => null]);

        $this->expectException(QueryException::class);
        User::create([
            'full_name' => 'بدون وسيلة دخول',
            'email' => 'nomethod@bunyan.ye',
            'phone' => '773333333',
            'system_role' => 'owner',
        ]);
    }

    public function test_pending_user_cannot_create_owner_profile(): void
    {
        $pending = User::create([
            'full_name' => 'مالك بانتظار الاعتماد',
            'email' => 'pending@bunyan.ye',
            'password_hash' => 'Secret@123',
            'phone' => '774444444',
            'system_role' => 'owner',
        ]);

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('Approval Required');
        Owner::create([
            'user_id' => $pending->user_id,
            'location_id' => Location::first()->location_id,
            'owner_type' => 'residential',
            'identity_number' => 'ID-PENDING-1',
        ]);
    }

    public function test_owner_cannot_also_become_provider(): void
    {
        $owner = User::where('email', 'owner@bunyan.ye')->first();

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('Role Mismatch');
        ServiceProvider::create([
            'user_id' => $owner->user_id,
            'location_id' => Location::first()->location_id,
            'provider_type' => 'contractor',
            'specialization' => 'بناء عظم',
            'license_number' => 'LIC-DUP-1',
        ]);
    }

    public function test_role_cannot_change_while_profile_exists(): void
    {
        $owner = User::where('email', 'owner@bunyan.ye')->first();

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('Cannot change system_role');
        $owner->update(['system_role' => 'provider']);
    }

    public function test_suspension_requires_reason_and_disables_profile_permissions(): void
    {
        $provider = User::where('email', 'provider@bunyan.ye')->first();
        $owner = User::where('email', 'owner@bunyan.ye')->first();

        $provider->update(['account_status' => 'suspended', 'status_reason' => 'مخالفة شروط الاستخدام']);
        $owner->update(['account_status' => 'suspended', 'status_reason' => 'بلاغات متكررة من المهنيين']);

        $profile = ServiceProvider::where('user_id', $provider->user_id)->first();
        $this->assertFalse($profile->can_submit_bids);
        $this->assertSame('unavailable', $profile->availability_status);
        $this->assertFalse(Owner::where('user_id', $owner->user_id)->first()->can_publish_projects);

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('chk_users_status_reason');
        User::where('email', 'admin@bunyan.ye')->first()
            ->update(['account_status' => 'suspended', 'status_reason' => null]);
    }

    public function test_reactivation_clears_status_reason(): void
    {
        $provider = User::where('email', 'provider@bunyan.ye')->first();
        $provider->update(['account_status' => 'suspended', 'status_reason' => 'مخالفة شروط الاستخدام']);
        $provider->update(['account_status' => 'active']);

        $this->assertNull($provider->fresh()->status_reason);
    }

    public function test_user_cannot_approve_himself(): void
    {
        $admin = User::where('email', 'admin@bunyan.ye')->first();

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('chk_users_no_self_action');
        $admin->update(['approved_by' => $admin->user_id]);
    }

    public function test_administrative_records_are_immutable_at_database_level(): void
    {
        $record = AdministrativeRecord::first();

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('Audit Integrity Violation');
        DB::table('administrative_records')
            ->where('record_id', $record->record_id)
            ->update(['notes' => 'محاولة تعديل غير مسموحة']);
    }

    public function test_only_active_admin_can_write_administrative_records(): void
    {
        $owner = User::where('email', 'owner@bunyan.ye')->first();

        $this->expectException(QueryException::class);
        $this->expectExceptionMessage('Authorization Violation');
        AdministrativeRecord::create([
            'admin_user_id' => $owner->user_id,
            'record_type' => 'system_note',
            'related_entity_type' => 'user',
            'related_entity_id' => $owner->user_id,
            'notes' => 'ملاحظة من حساب غير إداري',
        ]);
    }

    public function test_locations_lookup_endpoint_uses_unified_envelope(): void
    {
        $this->getJson('/api/v1/lookups/locations')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta', null)
            ->assertJsonCount(6, 'data')
            ->assertJsonPath('data.0.city', 'أمانة العاصمة')
            ->assertJsonCount(10, 'data.0.areas')
            ->assertJsonStructure(['data' => [['country', 'city', 'areas' => [['location_id', 'area']]]]]);
    }
}
